# Copyright 2025-2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.

import pytest

from conftest import test_RunUsbSession  # noqa F401


@pytest.fixture
def test_session(ep, address, bus_speed):
    return None
