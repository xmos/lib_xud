# Copyright 2026 XMOS LIMITED.
# This Software is subject to the terms of the XMOS Public Licence: Version 1.

# Standard requests on endpoint 0, handled by USB_GetSetupPacket() and
# USB_StandardRequests(). The host checks every byte the device returns and that
# rejected requests are STALLed. The descriptors are those in
# shared/test_control_std.xc.

import pytest

from conftest import test_RunUsbSession  # noqa F401
from usb_session import UsbSession
import usb_control as usb
from usb_control import ControlHost, setup_bytes


DEV_DESC = {
    "HS": [18, 1, 0x00, 0x02, 0xA1, 0xA2, 0xA3, 64, 0xB1, 0x20, 0x08, 0x00, 0x00, 0x01, 1, 2, 3, 1],
    "FS": [18, 1, 0x00, 0x02, 0xC1, 0xC2, 0xC3, 64, 0xB1, 0x20, 0x09, 0x00, 0x00, 0x01, 1, 2, 3, 2],
}

# (length, fill, bmAttributes): high speed is self-powered, full speed is not
CFG_DESC = {"HS": (64, 0x40, 0xC0), "FS": (100, 0x80, 0x80)}

OTHER_SPEED = {"HS": "FS", "FS": "HS"}

NEW_ADDRESS = 0x2A

# SET_ADDRESS takes effect 500us after its status stage. In USB clocks:
SET_ADDRESS_DELAY = 33000

# Vendor request that ends the test; the device checks each field
EXIT_REQUEST = setup_bytes(usb.H2D_VENDOR_DEV, 0xA5, wValue=0x1234, wIndex=0x5678)


def cfg_desc(speed, desc_type):
    length, fill, attributes = CFG_DESC[speed]
    desc = [(fill + i) & 0xFF for i in range(length)]
    desc[0] = 9
    desc[1] = desc_type
    desc[2] = length & 0xFF
    desc[3] = length >> 8
    desc[4] = 2
    desc[7] = attributes
    return desc


def get_descriptor(desc_type, index=0, wLength=255):
    return setup_bytes(
        usb.D2H_STANDARD_DEV, usb.GET_DESCRIPTOR, wValue=(desc_type << 8) | index, wLength=wLength
    )


def string_desc(text):
    desc = [2 + 2 * len(text), usb.DESC_STRING]
    for c in text:
        desc += [ord(c), 0]
    return desc


@pytest.fixture
def test_session(ep, address, bus_speed):

    session = UsbSession(
        bus_speed=bus_speed, run_enumeration=False, device_address=address
    )
    host = ControlHost(session, address)
    other = OTHER_SPEED[bus_speed]

    # Device descriptor: whole, then truncated by wLength
    dev = DEV_DESC[bus_speed]
    host.get(get_descriptor(usb.DESC_DEVICE, wLength=64), dev)
    host.get(get_descriptor(usb.DESC_DEVICE, wLength=8), dev[:8])

    # Configuration descriptor: truncated, exact and over-long requests.
    # A reply shorter than requested that fills its last packet ends with a
    # zero-length packet. The high-speed descriptor is 64 bytes, the full-speed
    # one 100, so each speed sees one case here and the other below.
    cfg = cfg_desc(bus_speed, usb.DESC_CONFIGURATION)
    host.get(get_descriptor(usb.DESC_CONFIGURATION, wLength=9), cfg[:9])
    host.get(
        get_descriptor(usb.DESC_CONFIGURATION, wLength=255),
        cfg,
        terminating_zlp=(len(cfg) % 64 == 0),
    )
    host.get(get_descriptor(usb.DESC_CONFIGURATION, wLength=len(cfg)), cfg)

    other_cfg = cfg_desc(other, usb.DESC_OTHER_SPEED)
    host.get(
        get_descriptor(usb.DESC_OTHER_SPEED, wLength=255),
        other_cfg,
        terminating_zlp=(len(other_cfg) % 64 == 0),
    )

    # The device qualifier is built from the other speed's device descriptor
    other_dev = DEV_DESC[other]
    host.get(
        get_descriptor(usb.DESC_DEVICE_QUALIFIER, wLength=10),
        [10, usb.DESC_DEVICE_QUALIFIER] + other_dev[2:8] + [other_dev[17], 0],
    )

    # Strings: language IDs, a string, a string cut to its header by wLength,
    # and an index past the end of the table
    host.get(get_descriptor(usb.DESC_STRING, 0), [4, usb.DESC_STRING, 0x09, 0x04])
    host.get(get_descriptor(usb.DESC_STRING, 1), string_desc("XMOS"))
    host.get(
        get_descriptor(usb.DESC_STRING, 2, wLength=2),
        string_desc("Standard requests")[:2],
    )
    host.unsupported(get_descriptor(usb.DESC_STRING, 3))

    # An unknown descriptor type, and a request that is not implemented
    host.unsupported(get_descriptor(0x0F))
    host.unsupported(setup_bytes(usb.H2D_STANDARD_DEV, usb.SET_DESCRIPTOR))

    # SET_ADDRESS: the status stage still uses the old address. Afterwards the
    # device ignores the old address and answers on the new one.
    host.set(setup_bytes(usb.H2D_STANDARD_DEV, usb.SET_ADDRESS, wValue=NEW_ADDRESS))
    host.setup(
        get_descriptor(usb.DESC_DEVICE, wLength=64),
        delay=SET_ADDRESS_DELAY,
        expect_ack=False,
    )
    host.address = NEW_ADDRESS
    host.get(get_descriptor(usb.DESC_DEVICE, wLength=64), dev)

    # Configuration
    host.get(setup_bytes(usb.D2H_STANDARD_DEV, usb.GET_CONFIGURATION, wLength=1), [0])
    host.set(setup_bytes(usb.H2D_STANDARD_DEV, usb.SET_CONFIGURATION, wValue=1))
    host.get(setup_bytes(usb.D2H_STANDARD_DEV, usb.GET_CONFIGURATION, wLength=1), [1])

    # Device status: bit 0 is self-powered, from the configuration descriptor
    self_powered = 1 if CFG_DESC[bus_speed][2] & 0x40 else 0
    host.get(
        setup_bytes(usb.D2H_STANDARD_DEV, usb.GET_STATUS, wLength=2), [self_powered, 0]
    )

    # Interface alternate setting. The descriptors have two interfaces.
    host.get(
        setup_bytes(usb.D2H_STANDARD_INT, usb.GET_INTERFACE, wIndex=1, wLength=1), [0]
    )
    host.set(setup_bytes(usb.H2D_STANDARD_INT, usb.SET_INTERFACE, wValue=3, wIndex=1))
    host.get(
        setup_bytes(usb.D2H_STANDARD_INT, usb.GET_INTERFACE, wIndex=1, wLength=1), [3]
    )
    host.unsupported(
        setup_bytes(usb.D2H_STANDARD_INT, usb.GET_INTERFACE, wIndex=2, wLength=1)
    )

    # Endpoint halt on IN and OUT endpoint 1
    for ep_addr in (0x81, 0x01):
        host.set(
            setup_bytes(
                usb.H2D_STANDARD_EP,
                usb.SET_FEATURE,
                wValue=usb.FEATURE_ENDPOINT_HALT,
                wIndex=ep_addr,
            )
        )
        host.get(
            setup_bytes(usb.D2H_STANDARD_EP, usb.GET_STATUS, wIndex=ep_addr, wLength=2),
            [1, 0],
        )
        if ep_addr & 0x80:
            host.stall_in(endpoint=1)
        else:
            host.stall_out(1, list(range(10)))
        host.set(
            setup_bytes(
                usb.H2D_STANDARD_EP,
                usb.CLEAR_FEATURE,
                wValue=usb.FEATURE_ENDPOINT_HALT,
                wIndex=ep_addr,
            )
        )
        host.get(
            setup_bytes(usb.D2H_STANDARD_EP, usb.GET_STATUS, wIndex=ep_addr, wLength=2),
            [0, 0],
        )

    # An endpoint number out of range
    host.unsupported(
        setup_bytes(
            usb.H2D_STANDARD_EP,
            usb.SET_FEATURE,
            wValue=usb.FEATURE_ENDPOINT_HALT,
            wIndex=0xA0,
        )
    )

    host.set(EXIT_REQUEST)

    return session
