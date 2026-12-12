#!/usr/bin/env python
# Copyright 2016-2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.
import os
import sys

from Pyxsim import testers
from usb_clock import Clock
from usb_phy_utmi import UsbPhyUtmi
import Pyxsim
import subprocess

args = {"arch": "xs3"}

TESTS_DIR = os.path.dirname(os.path.abspath(__file__))

# The parameters each test runs with at each test level, and the name of the
# build configuration for each combination. test_params.cmake reads the same
# file to declare the builds, so a parameter is written once.
# Note, HS tests will be skipped unless 85MIPS are available to lib_xud, and
# dummy_threads is in addition to the two threads of the test itself.
TEST_PARAMS = Pyxsim.TestParams(os.path.join(TESTS_DIR, "test_params.json"))


def create_if_needed(folder):
    if not os.path.exists(folder):
        # exist_ok avoids exception when multiple test processes create at the same time
        os.makedirs(folder, exist_ok=True)
    return folder


def get_usb_clk_phy(
    verbose=True,
    do_timeout=True,
    complete_fn=None,
    dut_exit_time=350000 * 1000 * 1000,  # in fs
    arch="xs2",
):

    if arch == "xs2":
        clk = Clock("XS1_USB_CLK", Clock.CLK_60MHz)
        phy = UsbPhyUtmi(
            "XS1_USB_RXD",
            "XS1_USB_RXA",  # rxa
            "XS1_USB_RXV",  # rxv
            "XS1_USB_RXE",  # rxe
            "tile[0]:XS1_PORT_8A",  # txd
            "tile[0]:XS1_PORT_1K",  # txv
            "tile[0]:XS1_PORT_1H",  # txrdy
            "XS1_USB_LS",
            "XS1_USB_XCVRSEL",
            "XS1_USB_TERMSEL",
            clk,
            verbose=verbose,
            do_timeout=do_timeout,
            complete_fn=complete_fn,
            dut_exit_time=dut_exit_time,
        )

    elif arch == "xs3":
        clk = Clock("XS1_USB_CLK", Clock.CLK_60MHz)
        phy = UsbPhyUtmi(
            "XS1_USB_RXD",
            "XS1_USB_RXA",  # rxa
            "XS1_USB_RXV",  # rxv
            "XS1_USB_RXE",  # rxe
            "tile[0]:XS1_PORT_8A",  # txd
            "tile[0]:XS1_PORT_1K",  # txv
            "tile[0]:XS1_PORT_1H",  # txrdy
            "XS1_USB_LS",
            "XS1_USB_XCVRSEL",
            "XS1_USB_TERMSEL",
            "XS1_USB_SUSPENDM",
            clk,
            verbose=verbose,
            do_timeout=do_timeout,
            complete_fn=complete_fn,
            dut_exit_time=dut_exit_time,
        )

    else:
        raise ValueError("Invalid architecture: " + arch)

    return (clk, phy)


def run_on(**kwargs):

    for name, value in kwargs.items():
        arg_value = args.get(name)
        if arg_value is not None and value != arg_value:
            return False

    return True


def generate_elf_disasm(binary, split_dir, disasm):
    cmd_elf = (
        "xobjdump --split " + binary + " --split-dir " + split_dir + " > /dev/null 2>&1"
    )
    cmd_disasm = "xobjdump -S " + binary + " -o " + disasm
    try:
        subprocess.run(cmd_elf, shell=True, check=True)
        subprocess.run(cmd_disasm, shell=True, check=True)
    except:
        print("Error running build disasm")
        sys.exit(1)


def do_usb_test(
    arch,
    ep,
    address,
    bus_speed,
    dummy_threads,
    core_freq,
    hbw_support,
    clk,
    phy,
    sessions,
    test_file,
    extra_tasks=[],
    verbose=False,
    capfd=None,
):
    xcov = eval(os.getenv("xcov"))

    # Shared test code for all RX tests using the test_rx application
    testname, _ = os.path.splitext(os.path.basename(test_file))

    desc = TEST_PARAMS.config_name(
        arch=arch,
        core_freq=core_freq,
        dummy_threads=dummy_threads,
        ep=ep,
        address=address,
        bus_speed=bus_speed,
        hbw_support=hbw_support,
    )
    binary = f"{testname}/bin/{desc}/{testname}_{desc}.xe"

    # Each combination of parameters is a build configuration of the test's
    # application (test_app.cmake), built here the first time a test needs it.
    # The core frequency selects the XN file, so each has its own build directory.
    Pyxsim.build(binary, build_dir=os.path.join(TESTS_DIR, f"build_{core_freq}"))

    assert len(sessions) == 1, "Multiple sessions not yet supported"


    if eval(os.getenv("xcov")):
        split_dir = f"{testname}/bin/{desc}/"
        disasm = f"{testname}/bin/{desc}/{testname}_{desc}.dump"
        generate_elf_disasm(binary, split_dir, disasm)

    for session in sessions:

        phy.session = session

        expect_folder = create_if_needed("expect")
        expect_filename = "{folder}/{test}_{arch}_{usb_speed}.expect".format(
            folder=expect_folder,
            test=testname,
            arch=arch,
            usb_speed=bus_speed,
        )

        expect_str = create_expect(session, expect_filename, verbose=verbose)

        # Send the list returned from create_expect directly to avoid creating
        # uniquely named .expect files with identical content, which can cause
        # issues when running tests with pytest-xdist.
        tester = testers.ComparisonTester(expect_str)

        simargs = get_sim_args(testname, desc)
        if session:
            simthreads = [clk, phy] + extra_tasks
        else:
            simthreads = []

        return Pyxsim.run(
            binary,
            tester,
            simthreads,
            simargs=simargs,
            capfd=capfd,
        )


def create_expect(session, filename, verbose=False):
    """Create the expect file for what packets should be reported by the DUT

    Returns:
        str: The lines written into the expect file as a single string.
    """

    full_expect_str = ""
    with open(filename, "w") as f:

        if verbose:
            print("EXPECTED OUTPUT:")

        if session == None:
            f.write("Test done\n")
            full_expect_str += "Test done\n"
            if verbose:
                print("Test done\n")
            return full_expect_str

        events = session.events

        packet_offset = 0

        for event in events:

            expect_str = event.expected_output(session.bus_speed, offset=packet_offset)
            packet_offset += event.event_count

            if verbose:
                print(str(expect_str), end=" ")

            f.write(str(expect_str))
            full_expect_str += str(expect_str)

        f.write("Test done\n")
        full_expect_str += "Test done\n"

        if verbose:
            print("Test done\n")
    return full_expect_str


def get_sim_args(testname, desc):
    sim_args = []

    instTracing = eval(os.getenv("enabletracing"))
    vcdTracing = eval(os.getenv("enablevcdtracing"))

    if instTracing or vcdTracing:

        log_folder = create_if_needed("logs")

        filename = "{log}/xsim_trace_{test}_{desc}".format(
            log=log_folder,
            test=testname,
            desc=desc,
        )

    if instTracing:

        sim_args += [
            "--trace-to",
            "{0}.txt".format(filename),
            "--enable-fnop-tracing",
        ]

    if vcdTracing:

        vcd_args = "-o {0}.vcd".format(filename)
        vcd_args += (
            " -tile tile[0] -ports -ports-detailed -instructions"
            " -functions -cycles -clock-blocks -pads -cores -usb"
        )

        sim_args += ["--vcd-tracing", vcd_args]

    return sim_args


def move_to_next_valid_packet(phy):
    while (
        phy.expect_packet_index < phy.num_expected_packets
        and phy.expected_packets[phy.expect_packet_index].dropped
    ):
        phy.expect_packet_index += 1


def check_received_packet(packet, phy):
    if phy.expected_packets is None:
        return

    move_to_next_valid_packet(phy)

    if phy.expect_packet_index < phy.num_expected_packets:
        expected = phy.expected_packets[phy.expect_packet_index]
        if packet != expected:
            print(
                "ERROR: packet {n} does not match expected packet".format(
                    n=phy.expect_packet_index
                )
            )

            print("Received:")
            sys.stdout.write(packet.dump())
            print("Expected:")
            sys.stdout.write(expected.dump())

        print("Received packet {} ok".format(phy.expect_packet_index))
        # Skip this packet
        phy.expect_packet_index += 1

        # Skip on past any invalid packets
        move_to_next_valid_packet(phy)

    else:
        print("ERROR: received unexpected packet from DUT")
        print("Received:")
        sys.stdout.write(packet.dump())

    if phy.expect_packet_index >= phy.num_expected_packets:
        print("Test done")
        phy.xsi.terminate()
