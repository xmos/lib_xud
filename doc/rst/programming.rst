
|newpage|

.. _sec_programming:

*****************
Programming guide
*****************

This section provides information on how to create a basic application using ``lib_xud``.

Includes
========

The application needs to include the header file `xud.h`.

Declarations
============

Arrays representing endpoint types for both IN and OUT endpoints should be declared. These must
each include one for endpoint 0, for example::

    /* Endpoint type tables */
    XUD_EpType epTypeTableOut[] = {XUD_EPTYPE_CTL | XUD_STATUS_ENABLE};
    XUD_EpType epTypeTableIn[] = {XUD_EPTYPE_CTL | XUD_STATUS_ENABLE};


The endpoint types are:

* ``XUD_EPTYPE_ISO``: Isochronous endpoint
* ``XUD_EPTYPE_INT``: Interrupt endpoint
* ``XUD_EPTYPE_BUL``: Bulk endpoint
* ``XUD_EPTYPE_CTL``: Control endpoint
* ``XUD_EPTYPE_DIS``: Disabled endpoint

``XUD_STATUS_ENABLE`` is ORed into the type of each endpoint that needs USB bus status updates (see
:ref:`sec_status_reporting`).

``main()``
==========

Within the ``main()`` function it is necessary to allocate the channels to connect the endpoints
and then create the top-level par containing calls to  ``XUD_Main()``, an endpoint 0 task and any
application specific endpoint tasks, for example::

    int main(void)
    {
        chan c_ep_out[1], c_ep_in[1];
        par
        {
            XUD_Main(c_ep_out, 1, c_ep_in, 1, null,
                     epTypeTableOut, epTypeTableIn, XUD_SPEED_HS, XUD_PWR_BUS);
            Endpoint0(c_ep_out[0], c_ep_in[0]);
        }
        return 0;
    }

``XUD_Main()`` connects to one end of every channel while the other end is passed to an endpoint
(either endpoint 0 or an application specific endpoint). Application specific endpoints are
connected using channel ends so the IN and OUT channel arrays need to be extended for each endpoint.

Endpoint addresses
==================

Endpoint 0 uses index 0 of both the endpoint type table and the channel array. The address of other
endpoints must also correspond to their index in the endpoint table and the channel array.

Sending and receiving data
==========================

An application specific endpoint can send data using ``XUD_SetBuffer()`` and receive data using
``XUD_GetBuffer()`` etc as described in :ref:`sec_basic_usage`.

Endpoint 0 implementation
=========================

``Endpoint0()`` takes an OUT and an IN channel end and initialises each with
``XUD_InitEp()``. In the endpoint loop, check each setup packet for
class-specific requests before calling ``USB_StandardRequests()``, which
stalls requests it does not recognise.

For example, the following XC code dispatches class requests for a HID mouse
on interface 0, then passes unhandled requests to ``USB_StandardRequests()``::

    XUD_Result_t result = USB_GetSetupPacket(ep0_out, ep0_in, sp);
    if(result == XUD_RES_OKAY)
    {
        result = XUD_RES_ERR;
        if(sp.bmRequestType.Type == USB_BM_REQTYPE_TYPE_CLASS &&
           sp.bmRequestType.Recipient == USB_BM_REQTYPE_RECIP_INTER &&
           sp.wIndex == 0)
        {
            result = HidInterfaceClassRequests(ep0_out, ep0_in, sp);
        }

        if(result == XUD_RES_ERR)
        {
            unsafe
            {
                result = USB_StandardRequests(ep0_out, ep0_in,
                    devDesc, sizeof(devDesc), cfgDesc, sizeof(cfgDesc),
                    null, 0, null, 0, stringDescriptors,
                    sizeof(stringDescriptors) / sizeof(stringDescriptors[0]),
                    sp, usbBusSpeed);
            }
        }
    }

The class handler returns ``XUD_RES_OKAY`` when it handles a request or
``XUD_RES_ERR`` when it does not. If ``result`` is ``XUD_RES_UPDATE``, call
``XUD_GetBusState()`` to distinguish a reset, suspend or resume event.
See :ref:`sec_control_endpoint_example` for the bus-state loop and
:ref:`sec_example` for the HID handler and descriptor requests.

``USB_StandardRequests()`` takes descriptor arrays for high speed and full
speed. If the full-speed device or configuration descriptor length is zero,
the corresponding high-speed descriptor is used for full-speed requests.

.. note::

    On bus reset the ``XUD_ResetEndpoint()`` function returns the negotiated USB speed (i.e. full
    or high speed).

Device descriptors
==================

Every USB device must provide a set of descriptors. They are used to identify the USB device’s
vendor ID, product ID and detail all the attributes of the advice as specified in the USB 2.0
specifications.

It is beyond the scope of this document to give details of writing a descriptor, please see the
relevant USB Specification Documents.
