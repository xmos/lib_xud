# Copyright 2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.
"""Control transfers built packet by packet.

UsbTransaction fills its packets with a counting pattern. The tests that use
this module check the bytes of each request and of the device's reply instead.
"""

from usb_event import UsbEvent
from usb_packet import (
    USB_PID,
    CreateSofToken,
    RxDataPacket,
    RxHandshakePacket,
    TokenPacket,
    TxDataPacket,
    TxHandshakePacket,
)
from usb_phy import USB_PKT_TIMINGS

# bmRequestType values
H2D_STANDARD_DEV = 0x00
H2D_STANDARD_INT = 0x01
H2D_STANDARD_EP = 0x02
D2H_STANDARD_DEV = 0x80
D2H_STANDARD_INT = 0x81
D2H_STANDARD_EP = 0x82
H2D_VENDOR_DEV = 0x40

# bRequest values
GET_STATUS = 0x00
CLEAR_FEATURE = 0x01
SET_FEATURE = 0x03
SET_ADDRESS = 0x05
GET_DESCRIPTOR = 0x06
SET_DESCRIPTOR = 0x07
GET_CONFIGURATION = 0x08
SET_CONFIGURATION = 0x09
GET_INTERFACE = 0x0A
SET_INTERFACE = 0x0B

# Descriptor types, in the high byte of wValue for GET_DESCRIPTOR
DESC_DEVICE = 1
DESC_CONFIGURATION = 2
DESC_STRING = 3
DESC_DEVICE_QUALIFIER = 6
DESC_OTHER_SPEED = 7

# Feature selectors
FEATURE_ENDPOINT_HALT = 0
FEATURE_TEST_MODE = 2

# Test selectors, in the high byte of wIndex for SET_FEATURE(TEST_MODE)
TEST_SE0_NAK = 3
TEST_PACKET = 4


def setup_bytes(bmRequestType, bRequest, wValue=0, wIndex=0, wLength=0):
    return [
        bmRequestType,
        bRequest,
        wValue & 0xFF,
        wValue >> 8,
        wIndex & 0xFF,
        wIndex >> 8,
        wLength & 0xFF,
        wLength >> 8,
    ]


class NoResponse(UsbEvent):
    """Check that the device stays off the bus for a number of USB clocks."""

    def __init__(self, clocks=400):
        self._clocks = clocks
        super().__init__()

    def __str__(self):
        return "NoResponse: " + str(self._clocks)

    @property
    def event_count(self):
        return 1

    def expected_output(self, bus_speed, offset=0):
        return ""

    def drive(self, usb_phy, bus_speed):
        for _ in range(self._clocks):
            usb_phy.wait(lambda x: usb_phy._clock.is_high())
            usb_phy.wait(lambda x: usb_phy._clock.is_low())
            if usb_phy.xsi.sample_port_pins(usb_phy._txv) == 1:
                print("ERROR: Unexpected packet from xCORE (NoResponse)")
                break


class ControlHost:
    """Adds the packets of control transfers on endpoint 0 to a session.

    ``delay`` is the gap, in USB clocks, left before each stage. It gives the
    device's endpoint 0 code time to handle the previous stage, since the test
    bench does not retry a NAKed transaction.

    Each transfer starts with a start-of-frame token, as the device treats
    3ms without one as a suspended bus.
    """

    # Gap between a start-of-frame token and the SETUP token that follows it
    SOF_TO_SETUP_DELAY = 100

    def __init__(self, session, address, ep0_max=64, delay=1500, frame=52):
        self.session = session
        self.address = address
        self.ep0_max = ep0_max
        self.delay = delay
        self.frame = frame

    def sof(self, delay=None):
        self.session.add_event(
            CreateSofToken(
                self.frame, interEventDelay=self.delay if delay is None else delay
            )
        )
        self.frame = (self.frame + 1) & 0x7FF

    def _token(self, pid, delay=None, address=None, endpoint=0):
        self.session.add_event(
            TokenPacket(
                pid=USB_PID[pid],
                address=self.address if address is None else address,
                endpoint=endpoint,
                interEventDelay=self.delay if delay is None else delay,
            )
        )

    def _ack(self):
        self.session.add_event(
            TxHandshakePacket(interEventDelay=USB_PKT_TIMINGS["RX_TO_TX_PACKET_DELAY"])
        )

    def setup(self, request, delay=None, address=None, expect_ack=True):
        self.sof(delay=delay)
        self._token("SETUP", delay=self.SOF_TO_SETUP_DELAY, address=address)
        self.session.add_event(TxDataPacket(pid=USB_PID["DATA0"], dataPayload=request))
        if expect_ack:
            self.session.add_event(RxHandshakePacket())
        else:
            self.session.add_event(NoResponse())

    def data_in(self, payload, terminating_zlp=False):
        """IN data stage. The first data packet after SETUP is DATA1."""
        chunks = [
            payload[i : i + self.ep0_max] for i in range(0, len(payload), self.ep0_max)
        ] or [[]]
        if terminating_zlp:
            chunks.append([])
        for n, chunk in enumerate(chunks):
            self._token("IN")
            pid = USB_PID["DATA0"] if n % 2 else USB_PID["DATA1"]
            self.session.add_event(RxDataPacket(pid=pid, dataPayload=chunk))
            self._ack()

    def status_out(self):
        self._token("OUT")
        self.session.add_event(TxDataPacket(pid=USB_PID["DATA1"], dataPayload=[]))
        self.session.add_event(RxHandshakePacket())

    def status_in(self):
        self._token("IN")
        self.session.add_event(RxDataPacket(pid=USB_PID["DATA1"], dataPayload=[]))
        self._ack()

    def stall_in(self, endpoint=0):
        self._token("IN", endpoint=endpoint)
        self.session.add_event(RxHandshakePacket(pid=USB_PID["STALL"]))

    def stall_out(self, endpoint, payload):
        self._token("OUT", endpoint=endpoint)
        self.session.add_event(TxDataPacket(pid=USB_PID["DATA0"], dataPayload=payload))
        self.session.add_event(RxHandshakePacket(pid=USB_PID["STALL"]))

    def get(self, request, reply, terminating_zlp=False):
        """Request with an IN data stage; ``reply`` is the data expected."""
        self.setup(request)
        self.data_in(reply, terminating_zlp=terminating_zlp)
        self.status_out()

    def set(self, request):
        """Request with no data stage."""
        self.setup(request)
        self.status_in()

    def unsupported(self, request):
        """Request the device should reject: the next IN stage is STALLed."""
        self.setup(request)
        self.stall_in()
