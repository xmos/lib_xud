#!/usr/bin/env python3
# Copyright 2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.
"""Regenerate lib_xud/src/core/XUD_IoLoop_vx4b.S from XUD_IoLoop.S.

The VX4B packet loop is a translation of the XS3 one. This script preprocesses
XUD_IoLoop.S for XS3, translates it with XAT, and applies the fixes XAT cannot
make itself. Run it after a change to XUD_IoLoop.S or the files it includes,
review the difference, and commit the result:

    source <XTC 15.x>/SetEnv.sh             # an XS3 xcc, for the preprocessing
    python tools/vx4b/translate_ioloop.py <path to XAT.py>

XAT needs the Python packages in its requirements.txt.

The translation covers one configuration: the full PID table
(XUD_FULL_PIDTABLE=1) and one transaction per microframe
(XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME=1). The suspend timings stay as macros.
"""

import argparse
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

REPO = Path(__file__).resolve().parents[2]
LIB = REPO / "lib_xud"
OUTPUT = LIB / "src" / "core" / "XUD_IoLoop_vx4b.S"

HEADER = """\
// Copyright 2026 XMOS LIMITED.
// This Software is subject to the terms of the XMOS Public Licence: Version 1.

// The USB packet loop for VX4B.
//
// Generated from XUD_IoLoop.S by tools/vx4b/translate_ioloop.py. Change that
// file or the script and regenerate; do not edit this one.
//
// One configuration only: the full PID table and one transaction per
// microframe.

#ifdef __VX4B__
#include <platform.h>
#ifndef PLATFORM_REFERENCE_MHZ
// The VX4B tools do not yet pass the XN file's reference clock to assembly
#define PLATFORM_REFERENCE_MHZ 100
#endif
#include "XUD_TimingDefines.h"
"""

FOOTER = "#endif\n"


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise SystemExit(f"Expected one occurrence of {old!r}, found {text.count(old)}")
    return text.replace(old, new)


def preprocess(output):
    """Preprocess the XS3 loop with the XS3 compiler on the PATH."""
    subprocess.run(
        ["xcc", "-target=XK-EVK-XU316", "-DXUD_FULL_PIDTABLE=1",
         "-I", LIB / "api", "-I", LIB / "src" / "core", "-I", LIB / "src" / "user",
         "-E", LIB / "src" / "core" / "XUD_IoLoop.S", "-o", output],
        check=True,
    )


def translate(xat, preprocessed, work):
    flat = work / "ioloop-xs3-flat.S"
    translated = work / "ioloop-xat.S"

    source = re.sub(r"^# .*\n", "", preprocessed.read_text(), flags=re.M)
    # XAT expects both instructions of an XS3 issue packet on one line.
    source = re.sub(r"\{([^{};\n]+)\n\s*([^{};\n]+)\}", r"{\1; \2}", source)
    flat.write_text(source)
    subprocess.run(
        [sys.executable, xat, flat, "--no-adjust-frames",
         "--verbose-vliw-errors", "-o", translated],
        check=True, env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1"},
    )
    return translated.read_text()


def fix_up(result):
    result = result.replace('.section .cp.const4,"aMc",@progbits,4', '.section .rodata,"a",@progbits')
    result = result.replace('.section .dp.data, "adw", @progbits', '.section .data,"aw",@progbits')
    result = re.sub(r"^\.(?:scheduling|linkset) .*$", "", result, flags=re.M)

    # Two issue packets XAT cannot translate.
    result = re.sub(
        r'^error TranslationError, .*?\{eq s2, s2, s6; shri s8, t3, 7\}"$',
        "    xor s2, s2, s6\n    seqz s2, s2\n    srli s8, t3, 7",
        result, flags=re.M,
    )
    result = re.sub(
        r'^error TranslationError, .*?\{\*retsp0 0; eq s4, s4, t3\}"$',
        "    xor s4, s4, t3\n    seqz s4, s4\n    ret",
        result, flags=re.M,
    )
    if "error TranslationError" in result:
        raise SystemExit("The translation still has untranslated instruction packets")

    # XAT emits the XS operand order. VX4 updates the second operand.
    result = re.sub(
        r"(\bxm\.crc32_inc\s+)(\w+),\s*(\w+),\s*(\w+),\s*(\w+),\s*(\d+)",
        r"\1\2, \5, \3, \4, \6",
        result,
    )

    # The tail slots are 32 bytes apart. The residual bit count increments by 8.
    result = replace_once(result, "    {xm.in t3, a0; xm.bru s6}", """\
    xm.in t3, a0
    lla a4, OutTail0
    sh2add a4, s6, a4
    jr a4""")
    result = replace_once(result, "    {xm.mkmski t3, 32; xm.bru s4}", """\
    xm.mkmski t3, 32
    lla a4, TxTail0s
    sh2add a4, s4, a4
    jr a4""")

    # Preserve the XS word slots while receiving arguments using the VX4 ABI.
    result = replace_once(result, "    xm.entsp 128", """    xm.entsp 160
    sw a4, 132(sp)
    sw a5, 136(sp)
    sw a6, 140(sp)
    sw a7, 144(sp)
    lw t3, 160(sp)
    sw t3, 148(sp)
    lw t3, 164(sp)
    sw t3, 152(sp)""")
    result = replace_once(result, "    xm.retsp 128", "    xm.retsp 160")
    result = result.replace("xm.clrsr 0x18", "xm.clrsr 0x8")
    result = replace_once(result, ".type XUD_LLD_IoLoop, @function", """\
.type XUD_LLD_IoLoop, @function
.resource_const XUD_LLD_IoLoop, "stack_frame_bytes", 160
.resource_list_add XUD_LLD_IoLoop, "callees", XUD_UsbTestModeHandler
.resource_list_empty XUD_LLD_IoLoop, "tail_callees"
.resource_list_empty XUD_LLD_IoLoop, "parallel_callees" """.rstrip())

    # The preprocessor expanded the suspend timings; keep them configurable.
    result = re.sub(r"(^suspendTimeout:\n\.long ).*$", r"\1SUSPEND_TIMEOUT_ticks", result, count=1, flags=re.M)
    result = re.sub(r"(^suspend_t_wtwrsths:\n\.long ).*$", r"\1SUSPEND_T_WTWRSTHS_ticks", result, count=1, flags=re.M)
    for symbol in ("SUSPEND_TIMEOUT_ticks", "SUSPEND_T_WTWRSTHS_ticks"):
        if result.count(symbol) != 1:
            raise SystemExit(f"{symbol} was not restored")

    # Tidy the blank runs and trailing spaces the preprocessor leaves behind.
    result = re.sub(r"[ \t]+$", "", result, flags=re.M)
    result = re.sub(r"\n{3,}", "\n\n", result).strip("\n") + "\n"
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("xat", type=Path, help="path to XAT.py")
    parser.add_argument("-o", "--output", type=Path, default=OUTPUT)
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        preprocessed = work / "ioloop-xs3-preprocessed.S"
        preprocess(preprocessed)
        body = fix_up(translate(args.xat.resolve(), preprocessed, work))
    args.output.write_text(HEADER + "\n" + body + "\n" + FOOTER)


if __name__ == "__main__":
    main()
