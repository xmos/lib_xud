# Copyright 2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.

# Test_SE0_NAK (USB 2.0 7.1.20). The host selects the test mode with
# SET_FEATURE(TEST_MODE), handled by USB_StandardRequests() and
# XUD_SetTestMode(). The device then NAKs every valid IN token, whatever its
# address and endpoint, and answers nothing else.

import pytest

from conftest import test_RunUsbSession  # noqa F401
from usb_packet import USB_PID, RxHandshakePacket, TokenPacket
from usb_session import UsbSession
import usb_control as usb
from usb_control import ControlHost, NoResponse, setup_bytes

# Test modes are high-speed only and entered through endpoint 0, so
# test_params.json limits this test to those


def in_token_naked(session, address, endpoint, delay):
    session.add_event(
        TokenPacket(
            pid=USB_PID["IN"], address=address, endpoint=endpoint, interEventDelay=delay
        )
    )
    session.add_event(RxHandshakePacket(pid=USB_PID["NAK"]))


@pytest.fixture
def test_session(ep, address, bus_speed):

    session = UsbSession(
        bus_speed=bus_speed, run_enumeration=False, device_address=address
    )
    host = ControlHost(session, address)

    host.set(
        setup_bytes(
            usb.H2D_STANDARD_DEV,
            usb.SET_FEATURE,
            wValue=usb.FEATURE_TEST_MODE,
            wIndex=usb.TEST_SE0_NAK << 8,
        )
    )

    in_token_naked(session, address, 0, host.delay)
    in_token_naked(session, 0x55, 3, host.delay)

    # Tokens other than IN get no response
    host.sof()
    session.add_event(NoResponse())
    in_token_naked(session, address, 0, host.delay)

    return session
