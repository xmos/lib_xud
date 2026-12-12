# Copyright 2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.
from pathlib import Path

from helpers import TEST_PARAMS


def test_build_configs():
    """CMake declares, for every test, the build configurations that the test bench runs."""
    tests_dir = Path(__file__).parent
    tests = sorted(path.parent.name for path in tests_dir.glob("test_*/CMakeLists.txt"))
    TEST_PARAMS.check_cmake(tests_dir / "test_params.cmake", tests=tests)
