
******************
Build time options
******************

This section lists build time configuration defines that impact the behaviour of `lib_xud`.

.. doxygendefine:: XUD_OSC_MHZ

On xcore.ai, set ``XUD_OSC_MHZ`` to match the board oscillator. Supported
values are ``10``, ``12``, ``19`` (19.2 MHz), ``24``, ``25``, ``27``, ``30`` and
``40``.

``XUD_CORE_CLOCK`` specifies the system frequency in MHz for USB port timing.
Set it to match the target's system frequency. It defaults to ``600`` on
xcore.ai and ``500`` on xcore-200.

.. doxygendefine:: XUD_SUSPEND_PHY

.. doxygendefine:: XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME

.. doxygendefine:: XUD_USB_ISO_EP_MAX_TXN_SIZE

.. doxygendefine:: XUD_WINUSB_DEVICE_INTERFACE_GUID_CONTROL

.. doxygendefine:: XUD_REQUEST_GET_MSOS_DESCRIPTOR
