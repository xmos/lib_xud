# Copyright 2016-2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.
import pytest

from conftest import test_RunUsbSession  # noqa F401
from usb_session import UsbSession
from usb_transaction import UsbTransaction
from usb_packet import CreateSofToken


@pytest.fixture
def test_session(ep, address, bus_speed, core_freq):
    start_length = 6
    end_length = start_length + 10
    frameNumber = 0

    session = UsbSession(
        bus_speed=bus_speed, run_enumeration=False, device_address=address
    )

    for pktLength in range(start_length, end_length):
        session.add_event(CreateSofToken(frameNumber, interEventDelay=6))
        frameNumber += 1
        session.add_event(
            UsbTransaction(
                session,
                deviceAddress=address,
                endpointNumber=ep,
                endpointType="ISO",
                transType="OUT",
                dataLength=pktLength,
                interEventDelay=[45, 15],
                ep_len=8
            )
        )
    if core_freq < 800:
        pytest.xfail("HBW 2txn test requires a 800MHz part")

    return session
