// Copyright 2021-2026 XMOS LIMITED.
// This Software is subject to the terms of the XMOS Public Licence: Version 1.

#include <assert.h>
#include <stddef.h>
#include <xcore/chanend.h>

#include "xud.h"
#include "XUD_USB_Defines.h"

extern XUD_ep_info ep_info[USB_MAX_NUM_EP];

/* Input a byte from XUD. chanend_in_byte() returns a char, and widening that
 * costs the receive path an instruction that the input itself makes redundant. */
__attribute__((always_inline)) static inline unsigned XUD_InByte(chanend_t c)
{
#if defined(__XS2A__) || defined(__XS3A__)
    unsigned byte;
    asm volatile("int %0, res[%1]" : "=r"(byte) : "r"(c));
    return byte;
#else
    return (unsigned char)chanend_in_byte(c);
#endif
}

void XUD_ResetEpStateByAddr(unsigned epAddr)
{

    unsigned pid = USB_PIDn_DATA0;

#if defined(__XS2A__)
    /* Check IN bit of address */
    if((epAddr & 0x80) == 0)
    {
        pid = USB_PID_DATA0;
    }
#endif

    if(epAddr & 0x80)
    {
        epAddr &= 0x7F;
        epAddr += USB_MAX_NUM_EP_OUT;
    }

    XUD_ep_info *ep = &ep_info[epAddr];
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    if(ep->epType != XUD_EPTYPE_ISO)
    {
        ep->pid = pid;
    }
#else
    ep->pid = pid;
#endif
}

void XUD_SetStallByAddr(int epNum)
{
    if(epNum & 0x80)
    {
        epNum &= 0x7f;
        epNum += 16;
    }

    XUD_ep_info *ep = &ep_info[epNum];

    unsigned *epReadyEntry = (unsigned *)ep->array_ptr;

    if(*epReadyEntry != 0)
    {
        /* Mark EP as not ready (and save that it was ready at Halting */
        ep->saved_array_ptr = *epReadyEntry;
        *epReadyEntry = 0;
    }
    ep->halted = USB_PIDn_STALL;
}

void XUD_SetStall(XUD_ep e)
{
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;

    XUD_SetStallByAddr((int)ep->epAddress);
}

void XUD_ClearStallByAddr(int epNum)
{
    unsigned handshake = USB_PIDn_NAK;

    /* Reset data PID */
    XUD_ResetEpStateByAddr((unsigned int)epNum);

    if(epNum & 0x80)
    {
        epNum &= 0x7F;
        epNum += USB_MAX_NUM_EP_OUT;
        handshake = 0;
    }

    XUD_ep_info *ep = &ep_info[epNum];

    /* Re-mark as ready if was ready before halting */
    if(ep->saved_array_ptr != 0)
    {
        unsigned *epReadyEntry = (unsigned *)ep->array_ptr;
        *epReadyEntry = ep->saved_array_ptr;
        ep->saved_array_ptr = 0;
    }

    /* Mark EP as un-halted */
    ep->halted = handshake;
}

void XUD_ClearStall(XUD_ep e)
{
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;

    XUD_ClearStallByAddr((int)ep->epAddress);
}

static inline XUD_Result_t XUD_GetBuffer_Start(volatile XUD_ep_info *ep, unsigned char buffer[])
{
    /* If EP is marked as halted do not mark as ready.. */
    do
    {
        /* Check if we missed a reset */
        if(ep->busUpdate)
        {
            return XUD_RES_UPDATE;
        }
    }
    while(ep->halted == USB_PIDn_STALL);

    /* Store buffer address in EP structure */
    ep->buffer = (unsigned) &buffer[0];

    /* Mark EP as ready */
    unsigned * array_ptr = (unsigned *)ep->array_ptr;
    *array_ptr = (unsigned) ep;

    return XUD_RES_OKAY;
}

__attribute__((always_inline)) static XUD_Result_t XUD_GetBuffer_Finish(chanend c, XUD_ep e, unsigned *datalength)
{   // NOCOVER
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;

    unsigned length;
    unsigned lengthTail;
    unsigned recv_length;


    /* Wait for XUD response */
    if(chanend_test_control_token_next_byte(c))
    {
        return XUD_RES_UPDATE;
    }

    /* Input packet length (words) */
    length = chanend_in_word(c);

#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    /* Input (micro) frame counter */
    unsigned frame = XUD_InByte(c);
#endif

    /* Input tail length (bytes) */
    lengthTail = XUD_InByte(c);

    /* Bits to bytes */
    lengthTail >>= 3;

    /* Words to bytes */
    length <<= 2;

    /* -2 length correction for CRC */
    recv_length = length + lengthTail - 2;

#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    unsigned ep_marked_ready = 0;
    if(!ep->out_err_flag && ep->actualPid == USB_PIDn_MDATA)
    {
        // We expect more data
        ep->buffer += recv_length;
        /* Mark EP as ready */
        unsigned * array_ptr = (unsigned *)ep->array_ptr;
        *array_ptr = (unsigned) ep;
        ep_marked_ready = 1;
    }
    unsigned got_sof = (ep->saved_frame != frame) ? 1 : 0;
    ep->saved_frame = frame;
#endif

#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME == 1)
    /* Load received PID */
    unsigned receivedPid = ep->actualPid;

    /* Check received PID vs expected PID */
    if(receivedPid != ep->pid)
    {
        *datalength = 0; /* Extra safety measure */
        XUD_Result_t res = XUD_GetBuffer_Start(ep, (unsigned char*)ep->buffer);
        if(res == XUD_RES_UPDATE) return res;
        return XUD_RES_ERR;
    }
    else
    {
        *datalength = recv_length;
    }
#endif

    /* ISO == 0 */
    if(ep->epType != XUD_EPTYPE_ISO)
    {
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
        /* Load received PID */
        unsigned receivedPid = ep->actualPid;

        /* Check received PID vs expected PID */
        if(receivedPid != ep->pid)
        {
            *datalength = 0; /* Extra safety measure */
            XUD_Result_t res = XUD_GetBuffer_Start(ep, (unsigned char*)ep->buffer);
            if(res == XUD_RES_UPDATE) return res;
            return XUD_RES_ERR;
        }
        else
        {
            *datalength = recv_length;
        }
#endif
#ifdef __XS2A__
        ep->pid ^= 0x8;
#else
        ep->pid ^= 0x88;
#endif
    }
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    else
    {
        /// Limitation: We only support a max of 2 transactions per OUT transfer. ep->current_transaction can only be 0 or 1
        unsigned current_transaction = ep->current_transaction;
        unsigned error = ep->out_err_flag; // If we're already in error from last transaction
        if(current_transaction == 0)
        {
            // 1st transaction can only be DATA0 or MDATA and it should see a sof
            if(!got_sof || (ep->actualPid == USB_PIDn_DATA1))
            {
                error = 1;
            }
        }
        else
        {
            // 2nd transaction can only be DATA1 and shouldn't see a sof
            if(got_sof || (ep->actualPid != USB_PIDn_DATA1))
            {
                error = 1;
            }
        }
        if(error)
        {
            if(ep_marked_ready)
            {
                // Can't undo having marked EP as ready, so set ep in error (ep->out_err_flag = 1) and handle at the finish of next packet.
                // NOTE, this assumes that we have an extra ep->max_len worth of memory in the buffer
                ep->out_err_flag = 1;
                return XUD_RES_WAIT;
            }
            else // For everything else, i.e whether we've detected an error this transaction or handling an error from the previous transaction,
                 //we roll back the buffer ptr, mark next transaction as index 0 and hope to eventually sync with a SOF
            {
                // Ignore everything recvd so far in this microframe
                // and mark EP ready with the original buffer start address
                ep->buffer = ep->save_buffer;
                /* Mark EP as ready */
                unsigned * array_ptr = (unsigned *)ep->array_ptr;
                *array_ptr = (unsigned) ep;
                ep->out_err_flag = 0;
                ep->remained = 0;
                ep->current_transaction = 0;
                return XUD_RES_WAIT;
            }
        }
        else if(ep_marked_ready) // No error and ep marked ready for receiving the next transaction in this microframe
        {
            ep->remained += recv_length;
            ep->current_transaction = 1; // We only support 2 transactions per microframe so USB_PIDn_MDATA can only be transaction 0, so setting next transaction to 1
            return XUD_RES_WAIT;
        }
        else // Not error and not marked ready. We must have received a complete transfer so return
        {
            // Received the full transfer. Notify client by setting *datalength to the
            // received transfer length
            *datalength = recv_length + ep->remained;
        }
    }
    #endif
    return XUD_RES_OKAY;

}  // NOCOVER

XUD_Result_t XUD_DoSetRequestStatus(XUD_ep ep_in)
{
    unsigned char tmp[8];

    /* Send 0 length packet */
    return XUD_SetBuffer(ep_in, tmp, 0);
}

#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
/// Initialise fields in the XUD_ep_info structure before marking EP ready for a new OUT transfer
__attribute__((always_inline)) static void XUD_initialise_OUT_transfer(volatile XUD_ep_info * ep, unsigned char buffer[])
{
    ep->current_transaction = 0;
    ep->remained = 0;
    ep->save_buffer = (unsigned)buffer;
}
#endif

XUD_Result_t XUD_GetBuffer(XUD_ep e, unsigned char buffer[], unsigned *datalength)
{
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    XUD_initialise_OUT_transfer(ep, buffer);
#endif
    XUD_Result_t result = XUD_GetBuffer_Start(ep, buffer);

    if(result == XUD_RES_UPDATE)
    {
        return result;
    }

    while(1)
    {
        result = XUD_GetBuffer_Finish(ep->client_chanend, e, datalength);

        /* If error (e.g. bad PID seq) try again */
        // return on okay and reset
        if((result == XUD_RES_OKAY) || (result == XUD_RES_UPDATE))
        {
            return result;
        }
    }
}

int XUD_SetReady_Out(XUD_ep e, unsigned char buffer[])
{
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    XUD_initialise_OUT_transfer(ep, buffer);
#endif
    return XUD_GetBuffer_Start(ep, buffer);
}

void XUD_GetData_Select(chanend c, XUD_ep e, unsigned *datalength, XUD_Result_t *result)
{
    (void)c;
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;

    *result = XUD_GetBuffer_Finish(ep->client_chanend, e, datalength);
}

XUD_Result_t XUD_GetSetupBuffer(XUD_ep e, unsigned char buffer[], unsigned *datalength)
{
    volatile XUD_ep_info *ep = (XUD_ep_info*) e;

    /* Check if we missed a bus state update */
    if(ep->busUpdate)
    {
        return XUD_RES_UPDATE;
    }

    /* Store buffer address in EP structure */
    ep->buffer = (unsigned) &buffer[0];

    /* Mark EP as ready for SETUP data */
    unsigned * array_ptr_setup = (unsigned *)ep->array_ptr_setup;
    *array_ptr_setup = (unsigned) ep;

    /* Wait for XUD response */
    if(chanend_test_control_token_next_byte(ep->client_chanend))
    {
        return XUD_RES_UPDATE;
    }

    /* Input packet length (words) */
    (void)chanend_in_word(ep->client_chanend);

    /* Input tail length (bytes) */
    /* TODO Check CT vs T */
    (void)chanend_in_control_token(ep->client_chanend);

    /* Reset PID toggling on receipt of SETUP (both IN and OUT) */
#ifdef __XS2A__
    ep->pid = USB_PID_DATA1;
#else
    ep->pid = USB_PIDn_DATA1;
#endif

    /* Reset IN EP PID */
    XUD_ep_info *ep_in = (XUD_ep_info*) ((unsigned)ep + (USB_MAX_NUM_EP_OUT * sizeof(XUD_ep_info)));
    ep_in->pid = USB_PIDn_DATA1;

    /* TODO check that this is the case */
    *datalength = 8;

    return XUD_RES_OKAY;
}


XUD_Result_t XUD_SetBuffer_Start(XUD_ep e, unsigned char buffer[], unsigned datalength)
{   // NOCOVER
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;


    while(1)
    {
        /* Check if we missed a reset */
        if(ep->busUpdate)
        {
            return XUD_RES_UPDATE;
        }

        /* If EP is marked as halted do not mark as ready.. */
        if(ep->halted != USB_PIDn_STALL)
        {
            break;
        }
    }

    unsigned send_len;
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    if(datalength > ep->max_len)
    {
        send_len = ep->max_len;
        ep->remained = datalength - send_len;
    }
    else
    {
        send_len = datalength;
        ep->remained =  0;
    }
#else
    send_len = datalength;
#endif

    int lengthWords = send_len >> 2;
    unsigned lengthTail = (send_len & 3) << 3; // zext(5)?

    if((lengthTail == 0) && (lengthWords != 0))
    {
        lengthWords -= 1;
        lengthTail = 32;
    }

    /* Store end of buffer address in EP structure */
    ep->buffer = (unsigned)(&buffer[0]) + (unsigned)(lengthWords * 4);

    /* XUD uses negative index */
    lengthWords *= -1;
    ep->actualPid = (unsigned)lengthWords; /* Re-use of actualPid entry - TODO rename */
    ep->tailLength = lengthTail;

#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    unsigned current_transaction = ep->current_transaction;
    if(ep->epType == XUD_EPTYPE_ISO)
    {
        if(ep->num_transactions  == 2)
        {
            if(current_transaction == 0)
            {
                ep->pid = USB_PIDn_DATA1;
            }
            else if(current_transaction == 1)
            {
                ep->pid = USB_PIDn_DATA0;
            }
        }
        else // ep->num_transactions == 1
        {
            ep->pid = USB_PIDn_DATA0;
        }
    }
#endif

    unsigned * array_ptr = (unsigned *)ep->array_ptr;
    *array_ptr = (unsigned) ep;

    return XUD_RES_OKAY;
}

XUD_Result_t XUD_SetBuffer_Finish(chanend c, XUD_ep e)
{   // NOCOVER
    (void)c;
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;

    /* Wait for XUD response */
    if(chanend_test_control_token_next_byte(ep->client_chanend))
    {
        return XUD_RES_UPDATE;
    }

    /* Data sent okay */
    unsigned frame = chanend_in_word(ep->client_chanend);
    (void)frame; /* Only high-bandwidth ISO uses the frame number */

    /* Don't do any PID toggling for Iso EP's */
    if(ep->epType != XUD_EPTYPE_ISO)
    {
        ep->pid ^= 0x88;
    }
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    else
    {
        unsigned got_sof = (ep->saved_frame != frame) ? 1 : 0; // Between this finish and the last, was there a SOF received.
        ep->saved_frame = frame;

        // Check if the finished transaction is correct wrt SOF information
        if(ep->current_transaction == 0)
        {
            if(!got_sof) // We expect to have received a SOF. Continue remaining in current_transaction=0 and retry from the start of this transfer
            {
                XUD_SetBuffer_Start(e, (unsigned char*)ep->save_buffer, ep->save_length);
                return XUD_RES_WAIT;
            }
            else if(ep->remained)
            {
                // Transfer not yet complete. Mark EP ready for next transection
                ep->current_transaction = 1;
                XUD_SetBuffer_Start(e, (unsigned char*)(ep->buffer+4), ep->remained); // TODO +4 to compensate for lengthTail. See XUD_SetBuffer_Start
                return XUD_RES_WAIT;
            }
        }
        else // current_transaction = 1
        {
            if(got_sof) // we dont expect to have received a sof
            {
                // This is error. Notify client, who is then expected to issue a new transfer
                return XUD_RES_ERR;
            }
        }
    }
#endif

    return XUD_RES_OKAY;
}   // NOCOVER

#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
/// Initialise fields in the XUD_ep_info structure before marking EP ready for a new IN transfer
__attribute__((always_inline)) static void XUD_initialise_IN_transfer(volatile XUD_ep_info * ep, unsigned char buffer[], unsigned datalength)
{
    unsigned N = 0;
    unsigned full_len = datalength;

    while(full_len != 0){
        unsigned len = (full_len >= ep->max_len) ? ep->max_len : full_len;
        full_len -= len;
        N++;
    }
    ep->current_transaction = 0;
    ep->save_buffer = (unsigned)buffer;
    ep->save_length = (unsigned)datalength;
    ep->num_transactions = N;
}
#endif

XUD_Result_t XUD_SetBuffer(XUD_ep e, unsigned char buffer[], unsigned datalength)
{
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    XUD_initialise_IN_transfer(ep, buffer, datalength);
#endif
    XUD_Result_t result = XUD_SetBuffer_Start(e, buffer, datalength);

    if(result == XUD_RES_UPDATE)
    {
        return result;
    }

    while(1)
    {
        result = XUD_SetBuffer_Finish(ep->client_chanend, e);
        if (result != XUD_RES_WAIT)
        {
            return result;
        }
    }
}

XUD_Result_t XUD_SetReady_In(XUD_ep e, unsigned char buffer[], int len)
{
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;
    XUD_initialise_IN_transfer(ep, buffer, (unsigned)len);
#endif
    return XUD_SetBuffer_Start(e, buffer, (unsigned int)len);
}

void XUD_SetData_Select(chanend c, XUD_ep e, XUD_Result_t *result)
{
    (void)c;
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;

    *result = XUD_SetBuffer_Finish(ep->client_chanend, e);
}

XUD_Result_t XUD_SetBuffer_EpMax(XUD_ep ep_in, unsigned char buffer[], unsigned datalength, unsigned epMax)
{
    int i = 0;
    XUD_Result_t result;

    /* Note: We could encompass this in the SetData function */
    if (datalength <= epMax)
    {
        /* Datalength is less than the maximum per transaction of the EP, so just send */
        result = XUD_SetBuffer(ep_in, buffer, datalength);
        return result;
    }
    else
    {
        /* Send first packet out and reset PID */
        if((result = XUD_SetBuffer(ep_in, buffer, epMax)) != XUD_RES_OKAY)
        {
            return result;
        }

        i += epMax;
        datalength -= epMax;

        while (1)
        {
            unsigned char *bufferPtr = &buffer[i];

            if (datalength > epMax)
            {
                /* PID Automatically toggled */
                if ((result = XUD_SetBuffer(ep_in, bufferPtr, epMax)) != XUD_RES_OKAY)
                    return result;

                datalength -= epMax;
                i += epMax;
            }
            else
            {
                /* PID automatically toggled */
                if ((result = XUD_SetBuffer(ep_in, bufferPtr, datalength)) != XUD_RES_OKAY)
                    return result;

                break; //out of while loop
            }
        }
    }

    return XUD_RES_OKAY;
}

void XUD_SetTestMode(XUD_ep ep, unsigned testMode)
{
    chanend_t c = ((volatile XUD_ep_info *)ep)->client_chanend;

    chanend_out_end_token(c);
    chanend_check_end_token(c);
    chanend_out_word(c, testMode);
    chanend_out_end_token(c);
    chanend_check_end_token(c);
}

void XUD_Kill(XUD_ep ep)
{
    XUD_SetTestMode(ep, 0);
}

#ifndef EP0_MAX_PACKET_SIZE
#define EP0_MAX_PACKET_SIZE (64)
#endif

/* TODO Should take ep max length as a param - currently hardcoded as 64 (#11384) */
XUD_Result_t XUD_DoGetRequest(XUD_ep ep_out, XUD_ep ep_in, unsigned char buffer[], unsigned length, unsigned requested)
{
    _Alignas(unsigned) unsigned char tmpBuffer[1024];
    unsigned rxlength;
    unsigned sendLength = ((int)length < (int)requested) ? length : requested;
    XUD_Result_t result;

    if ((result = XUD_SetBuffer_EpMax(ep_in, buffer, sendLength, EP0_MAX_PACKET_SIZE)) != XUD_RES_OKAY)
    {
        return result;
    }

    /* USB 2.0 8.5.3.2: Send < 0 length packet when data-length % 64 is 0
     * Note, we also don't want to try and send 2 zero-length packets i.e. if sendLength = 0 */
    if ((requested > length) && ((length % EP0_MAX_PACKET_SIZE) == 0))
    {
        XUD_SetBuffer(ep_in, tmpBuffer, 0);
    }

    /* Status stage - this should return -1 for reset or 0 for 0 length status stage packet */
    return XUD_GetBuffer(ep_out, tmpBuffer, &rxlength);
}

void XUD_CloseEndpoint(XUD_ep one)
{
    chanend_t c = ((volatile XUD_ep_info *)one)->client_chanend;

    chanend_out_end_token(c);       // Close channel to other side
    chanend_check_end_token(c);     // Close channel to this side
}

XUD_BusState_t XUD_GetBusState(XUD_ep one, XUD_ep *two)
{
    /* Input bus update control token */
    unsigned busStateCt = (unsigned char)chanend_in_control_token(((volatile XUD_ep_info *)one)->client_chanend);

    if (two != NULL)
    {
        busStateCt = (unsigned char)chanend_in_control_token(((volatile XUD_ep_info *)*two)->client_chanend);
    }

    switch(busStateCt)
    {
        case XUD_BUS_RESET:
            return XUD_BUS_RESET;
        case XUD_BUS_SUSPEND:
            return XUD_BUS_SUSPEND;
        case XUD_BUS_RESUME:
            return XUD_BUS_RESUME;
        case XUD_BUS_KILL:
            return XUD_BUS_KILL;
        default:
            assert(0);
            break;
    }
    return 0; // Unreachable
}

/* Clear busUpdate flag and mark endpoint as not ready */
static void XUD_EPUpdateCommon(XUD_ep one, XUD_ep *two)
{
    volatile XUD_ep_info *ep = (XUD_ep_info *)one;

    /* Clear ready flag (tidies small race where EP marked ready just after XUD clears ready due to reset */
    *(volatile unsigned *)ep->array_ptr = 0;

    /* Clear busUpdate flag */
    ep->busUpdate = 0;

    if (two != NULL)
    {
        ep = (XUD_ep_info *)*two;
        *(volatile unsigned *)ep->array_ptr = 0;
        ep->busUpdate = 0;
    }
}

XUD_Result_t XUD_AckBusState(XUD_ep one, XUD_ep *two)
{
    XUD_EPUpdateCommon(one, two);

    /* Send ack (value not important) */
    chanend_out_control_token(((volatile XUD_ep_info *)one)->client_chanend, 9);

    if (two != NULL)
    {
        chanend_out_control_token(((volatile XUD_ep_info *)*two)->client_chanend, 9);
    }

    return XUD_RES_OKAY;
}

XUD_BusSpeed_t XUD_ResetEndpoint(XUD_ep one, XUD_ep *two)
{
    XUD_EPUpdateCommon(one, two);

    /* Expect a word with speed */
    unsigned busSpeed = chanend_in_word(((volatile XUD_ep_info *)one)->client_chanend);

    if (two != NULL)
    {
        busSpeed = chanend_in_word(((volatile XUD_ep_info *)*two)->client_chanend);
    }

    return (XUD_BusSpeed_t) busSpeed;
}

XUD_ep XUD_InitEp(chanend c)
{
    return chanend_in_word(c);
}

// legacy

XUD_Result_t XUD_SetReady_OutPtr(XUD_ep e, unsigned addr)
{
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    XUD_initialise_OUT_transfer(ep, (unsigned char *)addr);
#endif
    return XUD_GetBuffer_Start(ep, (unsigned char *)addr);
}

XUD_Result_t XUD_SetReady_InPtr(XUD_ep e, unsigned addr, int len)
{
#if (XUD_USB_ISO_MAX_TXNS_PER_MICROFRAME > 1)
    volatile XUD_ep_info * ep = (XUD_ep_info*) e;
    XUD_initialise_IN_transfer(ep, (unsigned char*)addr, (unsigned)len);
#endif
    return XUD_SetBuffer_Start(e, (unsigned char *) addr, (unsigned int)len);
}
