# Copyright 2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.

# Endpoints that ask for bus state notifications are told about the reset at
# start-up and about a suspend and resume, and must acknowledge the last two
# before XUD carries on. The device's task uses XUD_GetBusState(),
# XUD_ResetEndpoint() and XUD_AckBusState() on a pair of endpoints and on a
# single endpoint. Data is looped back before the suspend and after the resume.

import pytest

from conftest import test_RunUsbSession  # noqa F401
from usb_packet import CreateSofToken
from usb_signalling import UsbSuspend, UsbResume
from usb_session import UsbSession
from usb_transaction import UsbTransaction

# The application uses fixed endpoint numbers, set in test_params.json


def loopback(session, address, ep, length, delay):
    for trans_type, ied in (("OUT", delay), ("IN", 500)):
        session.add_event(
            UsbTransaction(
                session,
                deviceAddress=address,
                endpointNumber=ep,
                endpointType="BULK",
                transType=trans_type,
                dataLength=length,
                interEventDelay=ied,
            )
        )


@pytest.fixture
def test_session(ep, address, bus_speed):

    pktLength = 10
    frameNumber = 52  # Note, for frame number 52 we expect A5 34 40 on the bus

    session = UsbSession(
        bus_speed=bus_speed, run_enumeration=False, device_address=address
    )

    # The endpoints handle the reset notification before the first packet
    loopback(session, address, ep, pktLength, 1000)

    # Leave the device time to finish the IN transaction before the
    # start-of-frame, which restarts its suspend timer
    session.add_event(CreateSofToken(frameNumber, interEventDelay=500))

    session.add_event(UsbSuspend(350000, suspendedPhy=False))
    session.add_event(UsbResume(suspendedPhy=False))

    session.add_event(CreateSofToken(frameNumber + 1, interEventDelay=2000))

    loopback(session, address, ep, pktLength + 1, 500)

    return session
