// Copyright 2026 XMOS LIMITED.
// This Software is subject to the terms of the XMOS Public Licence: Version 1.

// The USB packet loop for VX4B.
//
// Generated from XUD_IoLoop.S by tools/vx4b/translate_ioloop.py. Change that
// file or the script and regenerate; do not edit this one.
//
// One configuration only: the full PID table and one transaction per
// microframe.

#ifdef __VX4B__
#include <platform.h>
#ifndef PLATFORM_REFERENCE_MHZ
// The VX4B tools do not yet pass the XN file's reference clock to assembly
#define PLATFORM_REFERENCE_MHZ 100
#endif
#include "XUD_TimingDefines.h"

.section .rodata,"a",@progbits
.p2align 2
suspendTimeout:
.long SUSPEND_TIMEOUT_ticks
.text

.section .rodata,"a",@progbits
.p2align 2
suspend_t_wtwrsths:
.long SUSPEND_T_WTWRSTHS_ticks
.text
.globl UsbTestModeHandler_asm.nstackwords

.globl UsbTestModeHandler_asm
.type UsbTestModeHandler_asm, @function
.text
.p2align 4
UsbTestModeHandler_asm:
	xm.clrsr 0x8
	xm.clrsr 0x2
	xm.clre
	csrr t3,mtval
    xm.chkcti t3, 0x1
	xm.outcti t3, 0x1
    xm.in a0, t3
    xm.chkcti t3, 0x1
	xm.outcti t3, 0x1
    beqz a0, Return
    call XUD_UsbTestModeHandler
    ret

.globl ResetIntHandler.nstackwords

.globl ResetIntHandler
.type ResetIntHandler, @function
.text
.p2align 4
ResetIntHandler:
    xm.clrsr 0x8
    xm.clrsr 0x3

    csrr t3,mtval
    xm.setci t3, 0x2

    xm.clre

    lw s8, SavedSp
    mv sp, s8

    li a0, 1
    tail Return

.globl XUD_LLD_IoLoop.nstackwords
.globl XUD_LLD_IoLoop.maxthreads
.globl XUD_LLD_IoLoop.maxtimers
.globl XUD_LLD_IoLoop.maxchanends

.globl XUD_LLD_IoLoop
.type XUD_LLD_IoLoop, @function
.resource_const XUD_LLD_IoLoop, "stack_frame_bytes", 160
.resource_list_add XUD_LLD_IoLoop, "callees", XUD_UsbTestModeHandler
.resource_list_empty XUD_LLD_IoLoop, "tail_callees"
.resource_list_empty XUD_LLD_IoLoop, "parallel_callees"
.text

xta_start:
.p2align 4
XUD_IN_NotReady:
    lw t3, ((32 + 3))*4(sp)

    xm.ldw t3, s8(t3)
    bnez t3, XUD_IN_TxHandshake
    li t3, 0xc3
xta_ep_XUD_IN_NotReady:
    xm.outpwi a2, t3, 24
    {lw s8, ((22))*4(sp); li s6, 16}
xta_ep_Token_PID_IN_NotReady:

    xm.inpw t3, a0, 8
xta_ep_Token_EPCRC_IN_NotReady:

    {xm.setpsc a0, s6; srli t3, t3, 24}

    xm.ldw t3, t3(s8)

xta_targetD_Pid_Reserved:
xta_targetD_Pid_Out:
xta_targetD_Pid_Ack:
xta_targetD_Pid_Data0:
xta_targetD_Pid_Ping:
xta_targetD_Pid_Sof:
xta_targetD_Pid_Sof_NoChan:
xta_targetD_Pid_Nyet:
xta_targetD_Pid_Data2:
xta_targetD_Pid_Split:
xta_targetD_Pid_In:
xta_targetD_Pid_Nak:
xta_targetD_Pid_Data1:
xta_targetD_Pid_Pre:
xta_targetD_Pid_Setup:
xta_targetD_Pid_Stall:
xta_targetD_Pid_MData:
xta_targetD_Pid_Bad:

    jr t3

XUD_IN_TxHandshake:
lui t3, %hi(epAddr)
    addi t3,t3, %lo(epAddr)
    xm.ldw t3, a3(t3)
    lw t3,40( t3)

    beqz t3, XUD_IN_TxNak
XUD_IN_TxStall:
xta_ep_XUD_IN_TxHandshake:
    xm.outpwi a2, t3, 8
    {lw s8, ((22))*4(sp); li s6, 16}
xta_ep_Token_PID_IN_TxHandshake:

    xm.inpw t3, a0, 8
xta_ep_Token_EPCRC_IN_TxHandshake:

    {xm.setpsc a0, s6; srli t3, t3, 24}

    xm.ldw t3, t3(s8)

xta_targetE_Pid_Reserved:
xta_targetE_Pid_Out:
xta_targetE_Pid_Ack:
xta_targetE_Pid_Data0:
xta_targetE_Pid_Ping:
xta_targetE_Pid_Sof:
xta_targetE_Pid_Sof_NoChan:
xta_targetE_Pid_Nyet:
xta_targetE_Pid_Data2:
xta_targetE_Pid_Split:
xta_targetE_Pid_In:
xta_targetE_Pid_Nak:
xta_targetE_Pid_Data1:
xta_targetE_Pid_Pre:
xta_targetE_Pid_Setup:
xta_targetE_Pid_Stall:
xta_targetE_Pid_MData:
xta_targetE_Pid_Bad:

    jr t3

XUD_IN_TxNak:
    li t3, 0x5a
xta_ep_XUD_IN_TxNak:
    xm.outpwi a2, t3, 8
    {lw s8, ((22))*4(sp); li s6, 16}
xta_ep_Token_PID_TxNak:

    xm.inpw t3, a0, 8
xta_ep_Token_EPCRC_TxNak:

    {xm.setpsc a0, s6; srli t3, t3, 24}

    xm.ldw t3, t3(s8)

xta_targetF_Pid_Reserved:
xta_targetF_Pid_Out:
xta_targetF_Pid_Ack:
xta_targetF_Pid_Data0:
xta_targetF_Pid_Ping:
xta_targetF_Pid_Sof:
xta_targetF_Pid_Sof_NoChan:
xta_targetF_Pid_Nyet:
xta_targetF_Pid_Data2:
xta_targetF_Pid_Split:
xta_targetF_Pid_In:
xta_targetF_Pid_Nak:
xta_targetF_Pid_Data1:
xta_targetF_Pid_Pre:
xta_targetF_Pid_Setup:
xta_targetF_Pid_Stall:
xta_targetF_Pid_MData:
xta_targetF_Pid_Bad:

    jr t3

.p2align 4
Pid_In:
xta_ep_Pid_In_header:
    {xm.in s8, a0; addi a1, s6, -5}
    {srli s8, s8, 16; xm.mkmsk t3, a1}
    {and t3, s8, t3; lw s6, ((24))*4(sp)}

    {xm.shr s2, s8, a1; xm.ld8u s6,  t3(s6)}

    xor s2, s2, s6
    seqz s2, s2
    srli s8, t3, 7
    beqz s2, XUD_InvalidToken
    addi a3, s8, 16
    xm.ldw s2, a3(s3)
    beqz s2, XUD_IN_NotReady
    lw a1,16( s2)

XUD_IN_Ready:
    lw s6,12( s2)
    lw s4,28( s2)
    lw s2,24( s2)
    beqz s2, XUD_IN_SmallTxPacket

XUD_IN_Tx:
    xm.ldw t3, s2(s6)
    xm.crc32_inc s5, s2, t3, s7, 1
xta_ep_XUD_IN_TxLoop_PID:
    xm.outpwi a2, a1, 8

XUD_IN_Loop0:
xta_ep_XUD_IN_TxLoop_data0:
    {xm.out a2, t3; xm.brff s2, XUD_IN_TxLoopEnd}

XUD_IN_TxLoop:
    xm.ldw t3, s2(s6)
    xm.crc32_inc s5, s2, t3, s7, 1
xta_ep_XUD_IN_TxLoop_dataN:
    {xm.out a2, t3; xm.bt s2, XUD_IN_TxLoop}

XUD_IN_TxLoopEnd:
    {xm.mkmski s2, 32; xm.ldw t3, s2(s6)}
    xm.crcn s5, t3, s7, s4

XUD_IN_TxLoopEnd_CrcCalc:
    xm.crc32 s5, s2, s7
xta_ep_XUD_IN_TxLoop_dataLast:
    xm.outpw a2, t3, s4
XUD_IN_TxCrc:
xta_ep_XUD_IN_TxLoop_CRC:
    xm.outpwi a2, s5, 16

DoneTail:
    lw t3, ((32 + 3))*4(sp)
    xm.ldw t3, s8(t3)
    {xm.brff t3, XUD_IN_DoneTx; li t3, 8}

SetupReceiveHandShake:
xta_ep_SetupReceiveHandShake:
    {xm.setpsc a0, t3; lw s6, ((25))*4(sp)}

    xm.setsr 0x1

SetupTimeout:
    {xm.eeu s6; lw a1, ((26))*4(sp)}
xta_no_pauseA:
    xm.in t3, a1
    xm.getts t3, a1
    lw s7, g_txHandshakeTimeout
    add t3, t3, s7
    xm.setpt a1, t3
    xm.eeu a1

WaitForHandshake:
xta_target_TxHandshakeTimeOut:
xta_target_TxHandShakeReceived:
    xm.waiteu

.p2align 4
TxHandshakeTimeOut:
    xm.clre
xta_ep_TxHandshakeTimeOut:
    xm.in t3, a1
    tail NextToken

.p2align 4
TxHandShakeReceived:
xta_no_pauses:
    xm.in s6, s6
xta_ep_TxHandShakeReceived:
    xm.in t3, a0
    {xm.clrpt a1;
    srli t3, t3, 24}

    li s7, 0xd2

    {xm.clre; sub s7, t3, s7}
    bnez s7, NextToken

XUD_IN_DoneTx:
ClearInEpReady:
    {li s7, 0; xm.ldw s8, a3(s3)}
    xm.stw s7, a3(s3)
    lw t3,4( s8)
xta_no_pauseC:
    xm.out t3, s2
    tail NextToken

.p2align 6
.skip 56
XUD_IN_SmallTxPacket:
    xm.ldw s6, s2(s6)
xta_target_TxTail0s:
xta_target_TxTail1s:
xta_target_TxTail2s:
xta_target_TxTail3s:
xta_target_TxTail4s:
    xm.mkmski t3, 32
    lla a4, TxTail0s
    sh2add a4, s4, a4
    jr a4

.p2align 5
.skip 0
TxTail0s:

XUD_IN_TxPid_TailS0:
xta_ep_XUD_IN_TxPid_TailS0:
    xm.outpwi a2, a1, 8
XUD_IN_TxCrc_TailS0:
xta_ep_XUD_IN_TxCrc_TailS0:
    xm.outpwi a2, s2, 16
    tail DoneTail

.p2align 5
.skip 0
TxTail1s:
    xm.crcn s5, s6, s7, s4
    xm.crc32 s5, t3, s7
XUD_IN_TxPid_TailS1:
xta_ep_XUD_IN_TxPid_TailS1:
    xm.outpwi a2, a1, 8
xta_ep_XUD_IN_TxDat_TailS1:
    xm.outpwi a2, s6, 8
XUD_IN_TxCrc_TailS1:
xta_ep_XUD_IN_TxCrc_TailS1:
    xm.outpwi a2, s5, 16
    tail DoneTail

.p2align 5
.skip 0
TxTail2s:
    xm.crcn s5, s6, s7, s4
    xm.crc32 s5, t3, s7
XUD_IN_TxPid_TailS2:
xta_ep_XUD_IN_TxPid_TailS2:
    xm.outpwi a2, a1, 8
xta_ep_XUD_IN_TxDat_TailS2:
    xm.outpwi a2, s6, 16
XUD_IN_TxCrc_TailS2:
xta_ep_XUD_IN_TxCrc_TailS2:
    xm.outpwi a2, s5, 16
    tail DoneTail

.p2align 5
.skip 0
TxTail3s:
XUD_IN_TxPid_TailS3:
xta_ep_XUD_IN_TxPid_TailS3:
    xm.outpwi a2, a1, 8
xta_ep_XUD_IN_TxDat_TailS3:
    xm.outpwi a2, s6, 24
    xm.crcn s5, s6, s7, s4
    xm.crc32 s5, t3, s7
XUD_IN_TxCrc_TailS3:
xta_ep_XUD_IN_TxCrc_TailS3:
    xm.outpwi a2, s5, 16
    tail DoneTail

.p2align 5
.skip 0
TxTail4s:
XUD_IN_TxPid_TailS4:
xta_ep_XUD_IN_TxPid_TailS4:
    xm.outpwi a2, a1, 8
xta_ep_XUD_IN_TxDat_TailS4:
    xm.out a2, s6
    xm.crc32 s5, s6, s7
    xm.crc32 s5, t3, s7
XUD_IN_TxCrc_TailS4:
xta_ep_XUD_IN_TxCrc_TailS4:
    xm.outpwi a2, s5, 16
    tail DoneTail

.p2align 4
Pid_Setup:
xta_ep_Pid_Setup_header:
    {xm.in s8, a0; addi a1, s6, -5}
    {srli s8, s8, 16; xm.mkmsk t3, a1}
    {and t3, s8, t3; lw s6, ((24))*4(sp)}

    {xm.shr s2, s8, a1; xm.ld8u s6,  t3(s6)}

    xor s2, s2, s6
    seqz s2, s2
    srli s8, t3, 7
    beqz s2, XUD_InvalidToken
    addi s5, s8, 32
    xm.ldw a3, s5(s3)
    beqz a3, XUD_Setup_BuffFull
    lw a1,12( a3)

XUD_Setup_LoadBuffer:
    call doRXData
RxRet1:

    beqz s4, XUD_Setup_NotReady

XUD_Setup_ClearStall:

lui s4, %hi(epAddr)
    addi s4,s4, %lo(epAddr)

    addi t3, s8, 16
    {li a1, 0; xm.ldw t3, t3(s4)}
    sw a1,40( t3)

    xm.ldw t3, s8(s4)
    li s4, 0x5a
    sw s4,40( t3)

XUD_Setup_SendSetupAck:
    li t3, 0xd2
xta_ep_doRXData_Ack:
    xm.outpwi a2, t3, 8

XUD_Setup_StoreTailData:
    xm.stw a1, s5(s3)
    lw t3,4( a3)
xta_no_pauseE:
    xm.out t3, s2
xta_no_pauseF:
    xm.outcti t3, 0
    tail NextTokenAfterOut

XUD_Setup_BuffFull:
    lw s8, ((10))*4(sp)
xta_ep_XUD_Setup_BuffFull:
    xm.in t3, s8
    xm.setci a0, 0x17
    tail NextTokenAfterOut

.p2align 4
XUD_Setup_NotReady:
    tail NextTokenAfterOut

.p2align 4
.skip 0
Pid_Out:
xta_ep_Pid_Out_header:
    {xm.in s8, a0; addi a1, s6, -5}
    {srli s8, s8, 16; xm.mkmsk t3, a1}
    {and t3, s8, t3; lw s6, ((24))*4(sp)}

    {xm.shr s2, s8, a1; xm.ld8u s6,  t3(s6)}

    xor s2, s2, s6
    seqz s2, s2
    srli s8, t3, 7
    beqz s2, XUD_InvalidToken
    xm.ldw a3, s8(s3)
    beqz a3, XUD_TokenOut_BufferFull
    lw a1,12( a3)

OutReady:
    xm.bl.s doRXData
RxRet2:
CheckEpTypeOut:
    {li a1, 0; lw t3,20( a3)}
    beqz t3, StoreTailDataOut
    beqz s4, NextTokenAfterOut
DoOutNonIso:
    li t3, 0xd2
xta_ep_DoOutNonIso_Ack:
    xm.outpwi a2, t3, 8
    xm.syncr a2

StoreTailDataOut:
    lw t3,4( a3)
xta_no_pauseG:

    xm.out t3, s2

    xm.stw a1, s8(s3)
xta_no_pauseH:
    {xm.outt t3, s6; lw s4, ((21))*4(sp)}
    {lw s8, ((22))*4(sp); li s6, 16}
xta_ep_Token_PID_RxRet2:

    xm.inpw t3, a0, 8
xta_ep_Token_EPCRC_RxRet2:

    {xm.setpsc a0, s6; srli t3, t3, 24}

    xm.ldw t3, t3(s8)

xta_targetC_Pid_Reserved:
xta_targetC_Pid_Out:
xta_targetC_Pid_Ack:
xta_targetC_Pid_Data0:
xta_targetC_Pid_Ping:
xta_targetC_Pid_Sof:
xta_targetC_Pid_Sof_NoChan:
xta_targetC_Pid_Nyet:
xta_targetC_Pid_Data2:
xta_targetC_Pid_Split:
xta_targetC_Pid_In:
xta_targetC_Pid_Nak:
xta_targetC_Pid_Data1:
xta_targetC_Pid_Pre:
xta_targetC_Pid_Setup:
xta_targetC_Pid_Stall:
xta_targetC_Pid_MData:
xta_targetC_Pid_Bad:

    jr t3

.p2align 4
Err_RxErr:
    xm.clrsr 3
    xm.clre
    lw s8, ((15))*4(sp)
  xta_no_pauseAA:
    xm.in t3, s8
    xm.eeu s8
    lw s8, ((10))*4(sp)
  xta_ep_RxErr_RxALow:
    xm.in t3, s8
    xm.setsr 2
    tail NextToken

XUD_TokenOut_BufferFull:
  lw s7, ((10))*4(sp)
  xm.setci s7, 0x17
xta_ep_XUD_TokenOut_BufferFull:
  xm.inpw s2, a0, 8

XUD_TokenOut_WaitForPacketEnd:
xta_ep_XUD_TokenOut_WaitForPacketEnd:
  xm.in t3, s7

  lw s2, ((32 + 2))*4(sp)
  xm.ldw s2, s8(s2)
  beqz s2, PrimaryBufferFull_NoNak

XUD_TokenOut_Handshake:
lui s4, %hi(epAddr)
  addi s4,s4, %lo(epAddr)
  xm.ldw s4, s8(s4)
  lw t3,40( s4)
xta_ep_XUD_TokenOut_BufferFull_Nak:
  xm.outpwi a2, t3, 8
  xm.syncr a2

PrimaryBufferFull_NoNak:
  xm.setci a0, 0x17
  tail NextToken
Pid_Bad_RxData:
    {li s6, 16; lw s8, ((22))*4(sp)}
xta_ep_Token_EPCRC_doRXData:
    {xm.setpsc a0, s6; xm.ldw t3, s2(s8)}
xta_targetA_Pid_Reserved:
xta_targetA_Pid_Out:
xta_targetA_Pid_Ack:
xta_targetA_Pid_Data0:
xta_targetA_Pid_Ping:
xta_targetA_Pid_Sof:
xta_targetA_Pid_Sof_NoChan:
xta_targetA_Pid_Nyet:
xta_targetA_Pid_Data2:
xta_targetA_Pid_Split:
xta_targetA_Pid_In:
xta_targetA_Pid_Nak:
xta_targetA_Pid_Data1:
xta_targetA_Pid_Pre:
xta_targetA_Pid_Setup:
xta_targetA_Pid_Stall:
xta_targetA_Pid_MData:
xta_targetA_Pid_Bad:
    {jr t3; xm.clre}

doRXData:
xta_ep_Token_PID_doRXData:
    xm.inpw s2, a0, 8
    {xm.eeu a0; lw s6, ((10))*4(sp)}

    {srli s2, s2, 24; lw t3, ((23))*4(sp)}
    xm.ldw t3, s2(t3)
xta_targetB_Pid_Data0_RxData:
xta_targetB_Pid_Data2_RxData:
xta_targetB_Pid_Data1_RxData:
xta_targetB_Pid_MData_RxData:
xta_targetB_Pid_Bad_RxData:
    {xm.eeu s6; jr t3}

Pid_MData_RxData:
Pid_Data0_RxData:
Pid_Data1_RxData:
Pid_Data2_RxData:
    {sw s2,24( a3); addi s2, a1, -4}

GotRxPid:
xta_targetA_RxALow:
xta_targetA_NextRxWord:
    xm.waiteu

NextRxWord:
xta_ep_doRXData_dataN:
    xm.in t3, a0
    xm.crc32_inc s4, s2, t3, s7, 4
xta_targetB_RxALow:
xta_targetB_NextRxWord:
    {xm.waiteu; sw t3,0( s2)}

.p2align 5
.skip 20
RxALow:
xta_no_pause:
    {xm.in s6, s6; sub s2, s2, a1}
    {xm.endin s6, a0; srli s2, s2, 2}
RxTail:
xta_ep_doRXData_dataLast:
xta_target_OutTail0:
xta_target_OutTail1:
xta_target_OutTail2:
xta_target_OutTail3:
    xm.in t3, a0
    lla a4, OutTail0
    sh2add a4, s6, a4
    jr a4

.p2align 5
OutTail0:
    xm.crc32_inc s4, s2, s6, s7, 1
    {lw t3, ((16))*4(sp); xm.clre}
xta_targetA_RxRet1:
xta_targetA_RxRet2:
    xor s4, s4, t3
    seqz s4, s4
    ret

.p2align 5
OutTail1:
    {xm.clre; srli t3, t3, 24}
    xm.crc32_inc s4, s2, t3, s7, 1

    xm.ldwsp.s t3, ((17))*4
xta_targetB_RxRet1:
xta_targetB_RxRet2:
    xor s4, s4, t3
    seqz s4, s4
    ret

.p2align 5
OutTail2:
    {xm.clre; srli t3, t3, 16}
    xm.crc32_inc s4, s2, t3, s7, 1

    lw t3, ((18))*4(sp)
xta_targetC_RxRet1:
xta_targetC_RxRet2:
    xor s4, s4, t3
    seqz s4, s4
    ret

.p2align 5
OutTail3:
    {xm.clre; srli t3, t3, 8}
    xm.crc32_inc s4, s2, t3, s7, 1
    xm.stw t3, s2(a1)
    xm.ldwsp.s t3, ((19))*4
    xm.crc8 s4, a1, a2, s7
xta_targetD_RxRet1:
xta_targetD_RxRet2:
    xor s4, s4, t3
    seqz s4, s4
    ret

.p2align 4
Pid_Ping:
xta_ep_Pid_Ping_header:
    {xm.in s8, a0; addi a1, s6, -5}
    {srli s8, s8, 16; xm.mkmsk t3, a1}
    {and t3, s8, t3; lw s6, ((24))*4(sp)}

    {xm.shr s2, s8, a1; xm.ld8u s6,  t3(s6)}

    xor s2, s2, s6
    seqz s2, s2
    srli s8, t3, 7
    beqz s2, XUD_InvalidToken

LoadStatTablePing:
    xm.ldw t3, s8(s3)
    beqz t3, PrimaryBufferFull_PING

PrimaryBufferEmpty_PING:
    nop
    nop
    nop
    nop
    li t3, 0xd2
xta_ep_Ping_Ack:
    xm.outpwi a2, t3, 8
    tail NextTokenAfterPing

PrimaryBufferFull_PING:
lui t3, %hi(epAddr)
    addi t3,t3, %lo(epAddr)
    xm.ldw t3, s8(t3)
    lw t3,40( t3)

xta_ep_PingNotAck:
    xm.outpwi a2, t3, 8
    tail NextTokenAfterPing

.p2align 4
Pid_Sof:

xta_ep_Pid_Sof_header:
    xm.in s8, a0
    srli s8 , s8, 16
    li t3, 0x7ff
    and s8, s8, t3

    {xm.clrsr 0x3; lw t3, ((32 + 6))*4(sp)}
xta_no_pauseP:
    {xm.out t3, s8; lw s8, ((14))*4(sp)}
    xm.setci s8, 0x1
    lw s6, ((13))*4(sp)
xta_no_pauseN:
    xm.in t3, s8

    add t3, t3, s6
    xm.setd s8, t3

    xm.setci s8, 0x9
    xm.setsr 0x2

    tail Loop_BadPid

.p2align 4
Pid_Sof_NoChan:

xta_ep_Pid_SofNC_header:
    xm.in s8, a0

    {xm.clrsr 0x3; lw s8, ((14))*4(sp)}
    xm.setci s8, 0x1
    lw s6, ((13))*4(sp)
xta_no_pauseM:
    xm.in t3, s8

    add t3, t3, s6
    xm.setd s8, t3

    xm.setci s8, 0x9
    xm.setsr 0x2

    tail Loop_BadPid

.p2align 4
XUD_LLD_IoLoop:
    xm.entsp 160
    sw a4, 132(sp)
    sw a5, 136(sp)
    sw a6, 140(sp)
    sw a7, 144(sp)
    lw t3, 160(sp)
    sw t3, 148(sp)
    lw t3, 164(sp)
    sw t3, 152(sp)
    sw s2, 4(sp)
    sw s3, 8(sp)
    sw s4, 12(sp)
    sw s5, 16(sp)
    sw s6, 20(sp)
    sw s7, 24(sp)
    sw s8, 28(sp)
PortsOnStack:
    sw a1, ((10))*4(sp)
    sw a3, ((15))*4(sp)

SaveStackPointer:
    addi t3,sp, 0
lui s0, %hi(SavedSp)
    sw t3, %lo(SavedSp)(s0)

    lw t3, suspendTimeout
    sw t3, ((13))*4(sp)

ConfigRxReadyEventVector:
    lw s8, rx_rdy
    sw s8, ((25))*4(sp)
    xm.setci s8, 0x11
    xm.setci s8, 0x2
    li t3, 1
    xm.setd s8, t3
lui t3, %hi(TxHandShakeReceived)
    addi t3,t3, %lo(TxHandShakeReceived)
    xm.setv s8,t3

ConfigRxDEventVector:
    xm.setci a0, 0x1
    xm.setci a0, 0x2
lui t3, %hi(NextRxWord)
    addi t3,t3, %lo(NextRxWord)
    xm.setv a0,t3

ConfigRxA:
    xm.setci a1, 0x11
    xm.setci a1, 0x2
    li t3, 0
    xm.setd a1, t3
lui t3, %hi(RxALow)
    addi t3,t3, %lo(RxALow)
    xm.setv a1,t3
    xm.eeu a1
ConfigTxReadyIn:
    lw s8, tx_readyin
    sw s8, ((26))*4(sp)
    xm.setci s8, 0x1
lui t3, %hi(TxHandshakeTimeOut)
    addi t3,t3, %lo(TxHandshakeTimeOut)
    xm.setv s8,t3

SetupUsbTestMode:

lui s7, %hi(epChans0)
    addi s7,s7, %lo(epChans0)
    lw s8,0( s7)

lui t3, %hi(UsbTestModeHandler_asm)
    addi t3,t3, %lo(UsbTestModeHandler_asm)
    xm.setci s8, 0xa
    xm.setv s8,t3
    xm.eeu s8

    li s8, 16
    xm.ldw s8, s8(s7)

    xm.setci s8, 0xa
    xm.setv s8,t3
    xm.eeu s8

CrcRxResidualsOnStack:
    li t3, 0x7000
    sw t3, ((16))*4(sp)
    li t3, 0x80be
    sw t3, ((17))*4(sp)
    li t3, 0x3ffe
    sw t3, ((18))*4(sp)
    li t3, 0x3ffe
    sw t3, ((19))*4(sp)

    li t3, 0xf335
    sw t3, ((20))*4(sp)

    li t3, 0x3334
    sw t3, ((21))*4(sp)

    lw s3, ((32 + 4))*4(sp)

ConfigSofJump:
    lw t3, ((32 + 6))*4(sp)
lui s8, %hi(PidJumpTable)
    addi s8,s8, %lo(PidJumpTable)
    bnez t3, ConfigSofJump_Done
lui t3, %hi(Pid_Sof_NoChan)
    addi t3,t3, %lo(Pid_Sof_NoChan)

    li s7, 0xa5
    xm.stw t3, s7(s8)

ConfigSofJump_Done:
    sw s8, ((22))*4(sp)

lui s8, %hi(PidJumpTable_RxData)
    addi s8,s8, %lo(PidJumpTable_RxData)
    sw s8, ((23))*4(sp)

lui s8, %hi(crc5Table_Addr)
    addi s8,s8, %lo(crc5Table_Addr)
    sw s8, ((24))*4(sp)

ConfigRxErrEventVector:
    xm.setci a3, 0x11
    xm.setci a3, 0xa
lui t3, %hi(Err_RxErr)
    addi t3,t3, %lo(Err_RxErr)
    xm.setv a3,t3
    li t3, 1
    xm.setd a3, t3
    xm.eeu a3

    li t3, 0
    sw t3, ((12))*4(sp)

SetupSuspendResetTimer:
    xm.getr s8, 0x1
    xm.assert s8

    sw s8, ((14))*4(sp)

lui t3, %hi(ResetIntHandler)
    addi t3,t3, %lo(ResetIntHandler)
    xm.setv s8,t3

    xm.setci s8, 0x1
xta_no_pauseO:
    xm.in t3, s8
    lw s7, suspendTimeout
    add t3, t3, s7
    xm.setd s8, t3
    xm.setci s8, 0x9
    xm.setci s8, 0xa
    xm.eeu s8

    xm.setci a0, 0x17

    xm.clre
    xm.setsr 0x2
    tail NextToken

.p2align 4
.skip 0
NextToken:
    li s7, 0xa001

NextTokenAfterOut:
    xm.lddsp  s5,s4,((20)>>1)*8
Loop_BadPid:
NextTokenAfterPing:
    {lw s8, ((22))*4(sp); li s6, 16}
xta_ep_XUD_TokenRx_Pid:

    xm.inpw t3, a0, 8
xta_ep_XUD_TokenRx_EPCRC:

    {xm.setpsc a0, s6; srli t3, t3, 24}

    xm.ldw t3, t3(s8)

xta_targetG_Pid_Reserved:
xta_targetG_Pid_Out:
xta_targetG_Pid_Ack:
xta_targetG_Pid_Data0:
xta_targetG_Pid_Ping:
xta_targetG_Pid_Sof:
xta_targetG_Pid_Sof_NoChan:
xta_targetG_Pid_Nyet:
xta_targetG_Pid_Data2:
xta_targetG_Pid_Split:
xta_targetG_Pid_In:
xta_targetG_Pid_Nak:
xta_targetG_Pid_Data1:
xta_targetG_Pid_Pre:
xta_targetG_Pid_Setup:
xta_targetG_Pid_Stall:
xta_targetG_Pid_MData:
xta_targetG_Pid_Bad:

    jr t3

Pid_Reserved:
Pid_Ack:
Pid_NYet:
Pid_Nyet:
Pid_Data2:
Pid_Split:
Pid_Nak:
Pid_Pre:
Pid_Stall:
Pid_MData:
Pid_Data0:
Pid_Data1:
Pid_Bad:

XUD_InvalidToken:
    lw s8, ((10))*4(sp)
XUD_InvalidTok_waitforRXALow:
xta_ep_XUD_InvalidTok_waitforRXALow:
    xm.in t3, s8
    xm.setci a0, 0x17
    tail Loop_BadPid

xta_end:

.p2align 4
Return:
    xm.clre
    lw t3, ((14))*4(sp)
    xm.edu t3
    xm.freer t3

    lw t3, ((15))*4(sp)
    xm.setci t3, 0x1
    xm.edu t3
    xm.setci t3, 0x2

    lw t3, ((10))*4(sp)
    xm.edu t3

    lw s2, 4(sp)
    lw s3, 8(sp)
    lw s4, 12(sp)
    lw s5, 16(sp)
    lw s6, 20(sp)
    lw s7, 24(sp)
    lw s8, 28(sp)
    xm.retsp 160

.section .data,"aw",@progbits
.globl PidJumpTable
.type PidJumpTable, @function

.p2align 2

PidJumpTable:
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_MData
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Split
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Stall
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Setup
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Pre
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Data1
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Nak
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_In
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Data2
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_NYet
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Sof
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Ping
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Data0
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Ack
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Out
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad
.word Pid_Bad

.size PidJumpTable, .-PidJumpTable
.section .data,"aw",@progbits
.globl PidJumpTable_RxData
.type PidJumpTable_RxData, @function

.p2align 2

PidJumpTable_RxData:
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_MData_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Data1_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Data2_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Data0_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData
.word Pid_Bad_RxData

.size PidJumpTable_RxData, .-PidJumpTable_RxData

#endif
