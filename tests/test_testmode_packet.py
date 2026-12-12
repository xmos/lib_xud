# Copyright 2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.

# Test_Packet (USB 2.0 7.1.20). The host selects the test mode with
# SET_FEATURE(TEST_MODE), handled by USB_StandardRequests() and
# XUD_SetTestMode(). The device then sends the test packet repeatedly.

import pytest

from conftest import test_RunUsbSession  # noqa F401
from usb_packet import USB_PID, RxDataPacket
from usb_session import UsbSession
import usb_control as usb
from usb_control import ControlHost, setup_bytes

# Test modes are high-speed only and entered through endpoint 0, so
# test_params.json limits this test to those

# The data of the test packet, which is sent with a DATA0 PID and its CRC16
TEST_PACKET_PAYLOAD = (
    [0x00] * 9
    + [0xAA] * 8
    + [0xEE] * 8
    + [0xFE]
    + [0xFF] * 11
    + [0x7F, 0xBF, 0xDF, 0xEF, 0xF7, 0xFB, 0xFD]
    + [0xFC, 0x7E, 0xBF, 0xDF, 0xEF, 0xF7, 0xFB, 0xFD, 0x7E]
)

# USB clocks to wait for the first packet after the status stage, and for each
# packet after that. The device leaves a 2us (120 clock) gap between packets.
ENTER_TIMEOUT = 6000
REPEAT_TIMEOUT = 1000


@pytest.fixture
def test_session(ep, address, bus_speed, dummy_threads, core_freq):

    # The transmit loop in XUD_UsbTestModeHandler() takes six instructions for
    # each 32-bit word, which the PHY consumes in 4 USB clocks (66.7ns)
    if core_freq / (dummy_threads + 2) < 90:
        pytest.xfail("The test packet underruns below 90 MIPS")

    session = UsbSession(
        bus_speed=bus_speed, run_enumeration=False, device_address=address
    )
    host = ControlHost(session, address)

    host.set(
        setup_bytes(
            usb.H2D_STANDARD_DEV,
            usb.SET_FEATURE,
            wValue=usb.FEATURE_TEST_MODE,
            wIndex=usb.TEST_PACKET << 8,
        )
    )

    for timeout in (ENTER_TIMEOUT, REPEAT_TIMEOUT, REPEAT_TIMEOUT):
        session.add_event(
            RxDataPacket(
                pid=USB_PID["DATA0"], dataPayload=TEST_PACKET_PAYLOAD, timeout=timeout
            )
        )

    return session
