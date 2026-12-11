|newpage|

************************************
High bandwidth isochronous endpoints
************************************

``lib_xud`` provides support for high bandwidth isochronous endpoints on high-speed USB devices, as described in
Section 5.9.2 of the `USB 2.0 specification <https://usb.org/document-library/usb-20-specification>`_.
This enables higher data throughput by allowing multiple transactions per microframe.

The implementation in ``lib_xud`` has the following limitations:

* A maximum of 2 transactions per microframe is supported (the USB specification allows up to 3).
* The maximum data payload size per transaction is the same across all high bandwidth endpoints
* The maximum data payload size per transaction must be a multiple of 4 bytes.

.. warning::

    This feature is supported only on `xcore.ai` series devices running at a system frequency of 800 MHz due to the performance demands of high bandwidth transfers.

Enabling high bandwidth ISO endpoint support
============================================

High bandwidth ISO endpoint support is disabled by default. To enable it, the application must define XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME
to 2. This allows up to two transactions per microframe.

The XUD_USB_ISO_EP_MAX_TXN_SIZE define, sets the maximum payload size per ISO transaction.

High bandwidth ISO transfer support is communicated to the host via the ``wMaxPacketSize`` field in the
Standard AS Isochronous Audio Data Endpoint Descriptor. This field encodes both the maximum packet size
per transaction and the number of transactions per microframe. The format of this field is defined in
Table 9-13 of the `USB 2.0 specification <https://usb.org/document-library/usb-20-specification>`_.
Ensure that ``wMaxPacketSize`` is set correctly in the descriptor to reflect the desired max transaction length and
number of transactions per microframe.

High bandwidth transfer API usage
=================================

The ``lib_xud`` APIs used for handling high bandwidth transfers are:

* Asynchronous operation:
  :c:func:`XUD_SetReady_Out`, :c:func:`XUD_SetReady_In`, :c:func:`XUD_GetData_Select`, :c:func:`XUD_SetData_Select`

* Synchronous operation:
  :c:func:`XUD_GetBuffer`, :c:func:`XUD_SetBuffer`

Asynchronous operation
----------------------

To initiate an IN or OUT transfer, call :c:func:`XUD_SetReady_In` or :c:func:`XUD_SetReady_Out`, respectively.
This process is identical to that of standard (non-HiBW) isochronous transfers, except:

* These functions are called **once per transfer (i.e. once per microframe)**, not per transaction.
* For IN transfers, the ``buffer`` and ``len`` should cover the entire transfer.
* For OUT transfers, the buffer must be at least ``3 * XUD_USB_ISO_EP_MAX_TXN_SIZE`` bytes to accommodate temporary storage needed during error handling,
  even though only one transfer's worth of space is ultimately used.

Use :c:func:`XUD_GetData_Select` and :c:func:`XUD_SetData_Select` in an XC
``select`` to handle notifications from XUD. The handlers write one of the
following values to their result argument:

* ``XUD_RES_WAIT``: the transfer is still in progress. Wait for another notification.
* ``XUD_RES_OKAY``: the transfer completed successfully.
* ``XUD_RES_ERR``: the transfer failed. For an IN endpoint, submit a new transfer.
* ``XUD_RES_UPDATE``: the USB bus state changed. See :ref:`sec_status_reporting`.

Example of asynchronous operation
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

The following example uses endpoints without bus status reporting:

.. code-block:: c

    #include "xud.h"

    void ExampleEndpoint(chanend c_ep_out, chanend c_ep_in)
    {
        unsigned char rxBuffer[3 * XUD_USB_ISO_EP_MAX_TXN_SIZE];
        enum { IN_TRANSFER_SIZE = 2 * XUD_USB_ISO_EP_MAX_TXN_SIZE };
        unsigned char txBuffer[IN_TRANSFER_SIZE];
        for(int i = 0; i < IN_TRANSFER_SIZE; i++)
        {
            txBuffer[i] = i % 256; // Example data to send
        }

        unsigned length;
        XUD_Result_t result;

        XUD_ep ep_out = XUD_InitEp(c_ep_out);
        XUD_ep ep_in = XUD_InitEp(c_ep_in);

        /* Mark OUT endpoint as ready to receive */
        XUD_SetReady_Out(ep_out, rxBuffer);

        /* Mark IN endpoint as ready to send */
        XUD_SetReady_In(ep_in, txBuffer, sizeof(txBuffer));

        while(1)
        {
            select
            {
                case XUD_GetData_Select(c_ep_out, ep_out, length, result):
                    if(result == XUD_RES_OKAY)
                    {
                        /* Process received packet */
                        for(unsigned i = 0; i < length; i++)
                        {
                            // Process packet...
                        }
                        /* Mark EP as ready again */
                        XUD_SetReady_Out(ep_out, rxBuffer);
                    }
                    break;

                case XUD_SetData_Select(c_ep_in, ep_in, result):
                    if(result == XUD_RES_OKAY)
                    {
                        /* Packet successfully sent to host */
                        // Prepare next packet...
                        for(int i = 0; i < IN_TRANSFER_SIZE; i++)
                        {
                            txBuffer[i] = (txBuffer[i]+1) % 256; // Example data to send
                        }
                        XUD_SetReady_In(ep_in, txBuffer, sizeof(txBuffer));
                    }
                    else if(result == XUD_RES_ERR)
                    {
                        /* Retry the same data. */
                        XUD_SetReady_In(ep_in, txBuffer, sizeof(txBuffer));
                    }
                    break;
            }
        }
    }



Synchronous operation
---------------------

For synchronous operations, the functions :c:func:`XUD_SetBuffer` or :c:func:`XUD_GetBuffer` are called once per transfer and only
return once the transfer is complete.
The ``buffer`` and ``datalength`` parameters should cover the entire transfer size, the same as described for asynchronous operation.


