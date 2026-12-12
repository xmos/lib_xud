// Copyright 2026 XMOS LIMITED.
// This Software is subject to the terms of the XMOS Public Licence: Version 1.

/* Bus state notifications to endpoints: reset at start-up, then suspend and
 * resume. One task owns three endpoints that all ask for notifications. It
 * handles an OUT/IN pair with the two-endpoint forms of XUD_GetBusState(),
 * XUD_ResetEndpoint() and XUD_AckBusState(), and a lone OUT endpoint with the
 * single-endpoint forms. XUD waits for every endpoint to acknowledge a suspend
 * or resume, so the test stalls if an acknowledgement is lost.
 */
#include "xud_shared.h"

#define EP_COUNT_OUT    (3)
#define EP_COUNT_IN     (2)

#define PAIR_EP_NUM     (1)
#define LONE_EP_NUM     (2)

#define PKT_COUNT       (2)
#define PKT_LENGTH      (10)

#define BUS_UPDATE_COUNT (3)

XUD_EpType epTypeTableOut[EP_COUNT_OUT] = {XUD_EPTYPE_CTL, XUD_EPTYPE_BUL | XUD_STATUS_ENABLE, XUD_EPTYPE_BUL | XUD_STATUS_ENABLE};
XUD_EpType epTypeTableIn[EP_COUNT_IN] =   {XUD_EPTYPE_CTL, XUD_EPTYPE_BUL | XUD_STATUS_ENABLE};

/* Every endpoint has been sent the same notification by the time one of them
 * reports it. Returns 0 if it was the one expected. */
static testResult_t HandleBusUpdate(XUD_ep ep_out, XUD_ep ep_in, XUD_ep ep_lone, unsigned count)
{
    const XUD_BusState_t expected[BUS_UPDATE_COUNT] = {XUD_BUS_RESET, XUD_BUS_SUSPEND, XUD_BUS_RESUME};

    if(count >= BUS_UPDATE_COUNT)
    {
        return FAIL_UNEXPECTED_BUS_STATE;
    }

    XUD_BusState_t pairState = XUD_GetBusState(ep_out, ep_in);
    XUD_BusState_t loneState = XUD_GetBusState(ep_lone, null);

    if((pairState != expected[count]) || (loneState != expected[count]))
    {
        return FAIL_UNEXPECTED_BUS_STATE;
    }

    if(pairState == XUD_BUS_RESET)
    {
        if(XUD_ResetEndpoint(ep_out, ep_in) != XUD_TEST_SPEED)
        {
            return FAIL_BAD_BUS_SPEED;
        }
        if(XUD_ResetEndpoint(ep_lone, null) != XUD_TEST_SPEED)
        {
            return FAIL_BAD_BUS_SPEED;
        }
    }
    else
    {
        if(XUD_AckBusState(ep_out, ep_in) != XUD_RES_OKAY)
        {
            return FAIL_RX_BAD_RETURN_CODE;
        }
        if(XUD_AckBusState(ep_lone, null) != XUD_RES_OKAY)
        {
            return FAIL_RX_BAD_RETURN_CODE;
        }
    }

    return PASS;
}

/* Loop packets back from the OUT endpoint to the IN endpoint. The bus only
 * changes state while the task is waiting for an OUT packet. */
#pragma unsafe arrays
static testResult_t TestBusState(chanend c_out, chanend c_in, chanend c_lone)
{
    unsigned char buffer[1024];
    unsigned length;
    unsigned updates = 0;
    unsigned packets = 0;

    XUD_ep ep_out  = XUD_InitEp(c_out);
    XUD_ep ep_in   = XUD_InitEp(c_in);
    XUD_ep ep_lone = XUD_InitEp(c_lone);

    set_core_fast_mode_on();

    while(packets < PKT_COUNT)
    {
        XUD_Result_t result = XUD_GetBuffer(ep_out, buffer, length);

        if(result == XUD_RES_UPDATE)
        {
            testResult_t fail = HandleBusUpdate(ep_out, ep_in, ep_lone, updates);

            if(fail)
            {
                return fail;
            }
            updates++;
            continue;
        }

        if(result != XUD_RES_OKAY)
        {
            return FAIL_RX_BAD_RETURN_CODE;
        }

        unsafe
        {
            unsigned fail = RxDataCheck(buffer, length, PAIR_EP_NUM, PKT_LENGTH + packets);

            if(fail)
            {
                return fail;
            }
        }

        if(XUD_SetBuffer(ep_in, buffer, length) != XUD_RES_OKAY)
        {
            return FAIL_UNEXPECTED_STATUS;
        }
        packets++;
    }

    if(updates != BUS_UPDATE_COUNT)
    {
        return FAIL_UNEXPECTED_BUS_STATE;
    }

    return PASS;
}

#ifdef XUD_SIM_RTL
int testmain()
#else
int main()
#endif
{
    chan c_ep_out[EP_COUNT_OUT], c_ep_in[EP_COUNT_IN];

    par
    {
        XUD_Main(c_ep_out, EP_COUNT_OUT, c_ep_in, EP_COUNT_IN,
                null, epTypeTableOut, epTypeTableIn, XUD_TEST_SPEED, XUD_PWR_BUS);

        {
            testResult_t fail = TestBusState(c_ep_out[PAIR_EP_NUM], c_ep_in[PAIR_EP_NUM], c_ep_out[LONE_EP_NUM]);

            XUD_ep ep0 = XUD_InitEp(c_ep_out[0]);
            XUD_Kill(ep0);

            if(fail)
                TerminateFail(fail);
            else
                TerminatePass(fail);
        }

        dummyThreads();
    }

    return 0;
}

#include "src/shared.xc"
