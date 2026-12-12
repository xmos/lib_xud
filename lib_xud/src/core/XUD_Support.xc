// Copyright 2013-2026 XMOS LIMITED.
// This Software is subject to the terms of the XMOS Public Licence: Version 1.
#include "XUD_Support.h"
#include <xs1.h>

#ifdef __VX4B__
unsigned XUD_Sup_GetResourceId(chanend c)
{
    unsigned id;
    asm("mv %0, %1" : "=r"(id) : "r"(c));
    return id;
}

unsigned char XUD_Sup_inct(XUD_chan c)
{
    unsigned char token;
    asm volatile("xm.inct %0, %1" : "=r"(token) : "r"(c));
    return token;
}

void XUD_Sup_outuint(XUD_chan c, unsigned word)
{
    asm volatile("xm.out %0, %1" :: "r"(c), "r"(word));
}

void XUD_Sup_outct(XUD_chan c, unsigned char token)
{
    asm volatile("xm.outct %0, %1" :: "r"(c), "r"(token));
}
#else
// Force external definitions of inline functions in this file.
extern inline unsigned XUD_Sup_GetResourceId(chanend c);
extern inline unsigned char XUD_Sup_inct(XUD_chan c);
extern inline unsigned char XUD_Sup_int(XUD_chan c);
extern inline unsigned char XUD_Sup_testct(XUD_chan c);
extern inline void XUD_Sup_outuint(XUD_chan c, unsigned x);
extern inline void XUD_Sup_outct(XUD_chan c, unsigned char x);
#endif
