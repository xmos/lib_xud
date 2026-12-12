// Copyright 2026 XMOS LIMITED.
// This Software is subject to the terms of the XMOS Public Licence: Version 1.

/* Endpoint 0 served by USB_GetSetupPacket() and USB_StandardRequests().
 *
 * The descriptors are not those of a real device: the test bench checks each
 * reply byte for byte, so they are patterns that tell the high-speed and
 * full-speed versions apart. tests/test_control_std_requests.py holds the same
 * values.
 */
#include <string.h>
#include "xud_device.h"

#define CFG_DESC_LENGTH_HS (64)  /* A multiple of the endpoint 0 packet size */
#define CFG_DESC_LENGTH_FS (100)

/* Vendor request the host sends to end the test */
#define TEST_REQUEST_EXIT   (0xA5)
#define TEST_REQUEST_WVALUE (0x1234)
#define TEST_REQUEST_WINDEX (0x5678)

/* How long to leave a USB test mode running before exiting */
#define TEST_MODE_RUN_TICKS (30000)

XUD_EpType epTypeTableOut[EP_COUNT_OUT] = {XUD_EPTYPE_CTL, XUD_EPTYPE_BUL, XUD_EPTYPE_BUL, XUD_EPTYPE_BUL, XUD_EPTYPE_BUL};
XUD_EpType epTypeTableIn[EP_COUNT_IN] =   {XUD_EPTYPE_CTL, XUD_EPTYPE_BUL, XUD_EPTYPE_BUL, XUD_EPTYPE_BUL, XUD_EPTYPE_BUL};

static unsigned char devDesc_hs[18] =
{
    18, USB_DESCTYPE_DEVICE, 0x00, 0x02, 0xA1, 0xA2, 0xA3, 64,
    0xB1, 0x20, 0x08, 0x00, 0x00, 0x01, 1, 2, 3, 1
};

static unsigned char devDesc_fs[18] =
{
    18, USB_DESCTYPE_DEVICE, 0x00, 0x02, 0xC1, 0xC2, 0xC3, 64,
    0xB1, 0x20, 0x09, 0x00, 0x00, 0x01, 1, 2, 3, 2
};

static unsigned char cfgDesc_hs[CFG_DESC_LENGTH_HS];
static unsigned char cfgDesc_fs[CFG_DESC_LENGTH_FS];

static void InitCfgDesc(unsigned char desc[], unsigned length, unsigned fill, unsigned bmAttributes)
{
    for(unsigned i = 0; i < length; i++)
    {
        desc[i] = fill + i;
    }
    desc[0] = 9;
    desc[1] = USB_DESCTYPE_CONFIGURATION;
    desc[2] = length & 0xff;
    desc[3] = length >> 8;
    desc[4] = 2;              /* bNumInterfaces */
    desc[7] = bmAttributes;   /* Bit 6: self-powered */
}

unsigned test_func(chanend c_ep_out[EP_COUNT_OUT], chanend c_ep_in[EP_COUNT_IN])
{
    XUD_ep ep0_out = XUD_InitEp(c_ep_out[0]);
    XUD_ep ep0_in  = XUD_InitEp(c_ep_in[0]);
    USB_SetupPacket_t sp;

    InitCfgDesc(cfgDesc_hs, CFG_DESC_LENGTH_HS, 0x40, 0xC0);
    InitCfgDesc(cfgDesc_fs, CFG_DESC_LENGTH_FS, 0x80, 0x80);

    unsafe
    {
        char * unsafe stringDescriptors[] =
        {
            "\x09\x04",     /* Language ID (US English) */
            "XMOS",
            "Standard requests",
        };

        while(1)
        {
            XUD_Result_t result = USB_GetSetupPacket(ep0_out, ep0_in, sp);

            /* The test has no bus reset, so nothing but a SETUP is expected */
            if(result != XUD_RES_OKAY)
            {
                TerminateFail(FAIL_RX_BAD_RETURN_CODE);
            }

            unsigned bmRequestType = (sp.bmRequestType.Direction << 7) | (sp.bmRequestType.Type << 5) | sp.bmRequestType.Recipient;

            if(bmRequestType == USB_BMREQ_H2D_VENDOR_DEV)
            {
                /* Check every field of the parsed request */
                if((sp.bRequest != TEST_REQUEST_EXIT) || (sp.wValue != TEST_REQUEST_WVALUE)
                    || (sp.wIndex != TEST_REQUEST_WINDEX) || (sp.wLength != 0))
                {
                    TerminateFail(FAIL_RX_DATAERROR);
                }

                /* Composing the request again gives the bytes the host sent */
                const unsigned char expected[8] = {USB_BMREQ_H2D_VENDOR_DEV, TEST_REQUEST_EXIT,
                    TEST_REQUEST_WVALUE & 0xff, TEST_REQUEST_WVALUE >> 8,
                    TEST_REQUEST_WINDEX & 0xff, TEST_REQUEST_WINDEX >> 8, 0, 0};
                unsigned char composed[8];

                USB_ComposeSetupBuffer(sp, composed);

                for(int i = 0; i < 8; i++)
                {
                    if(composed[i] != expected[i])
                    {
                        TerminateFail(FAIL_RX_DATAERROR);
                    }
                }

                if(XUD_DoSetRequestStatus(ep0_in) != XUD_RES_OKAY)
                {
                    TerminateFail(FAIL_RX_BAD_RETURN_CODE);
                }
                break;
            }

            result = USB_StandardRequests(ep0_out, ep0_in,
                        devDesc_hs, sizeof(devDesc_hs), cfgDesc_hs, sizeof(cfgDesc_hs),
                        devDesc_fs, sizeof(devDesc_fs), cfgDesc_fs, sizeof(cfgDesc_fs),
                        stringDescriptors, sizeof(stringDescriptors)/sizeof(stringDescriptors[0]),
                        sp, XUD_TEST_SPEED);

            if((bmRequestType == USB_BMREQ_H2D_STANDARD_DEV) && (sp.bRequest == USB_SET_FEATURE) && (sp.wValue == USB_TEST_MODE))
            {
                /* XUD does not return from a test mode, so it cannot be killed.
                 * Leave it running for the host to check, then stop. */
                timer t;
                unsigned time;
                t :> time;
                t when timerafter(time + TEST_MODE_RUN_TICKS) :> void;
                TerminatePass(0);
            }

            if(result == XUD_RES_ERR)
            {
                /* Request not handled: STALL until the next SETUP */
                XUD_SetStall(ep0_out);
                XUD_SetStall(ep0_in);
            }
            else if(result != XUD_RES_OKAY)
            {
                TerminateFail(FAIL_RX_BAD_RETURN_CODE);
            }
        }
    }

    XUD_Kill(ep0_out);
    return 0;
}
