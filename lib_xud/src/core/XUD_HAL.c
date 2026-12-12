// Copyright 2019-2026 XMOS LIMITED.
// This Software is subject to the terms of the XMOS Public Licence: Version 1.

/* See XUD_HAL.xc */
unsigned int XUD_HAL_GetVBusState_(void);
unsigned int XUD_HAL_GetVBusState(void) __attribute__((weak));

unsigned int XUD_HAL_GetVBusState(void)
{
    return XUD_HAL_GetVBusState_();
}

#ifdef __VX4B__
#include <xcore/hwtimer.h>
#include <xcore/port.h>
#include <xcore/port_protocol.h>
#include <xcore/select.h>
#include <xsystem/local_tile.h>
#include <xsystem/switch.h>

#include "XUD_HAL.h"

extern port_t flag0_port;
extern port_t flag1_port;
extern port_t p_usb_clk;
extern port_t p_usb_rxd;
extern port_t p_usb_txd;
extern port_t tx_readyin;
extern port_t tx_readyout;
extern port_t rx_rdy;
extern xclock_t rx_usb_clk;
extern xclock_t tx_usb_clk;

void XUD_SetCrcTableAddr(unsigned address);

unsigned XtlSelFromMhz(unsigned mhz)
{
    switch (mhz)
    {
        case 10: return 0;
        case 12: return 1;
        case 25: return 2;
        case 30: return 3;
        case 19: return 4; /* 19.2 MHz */
        case 24: return 5;
        case 27: return 6;
        case 40: return 7;
        default: __builtin_trap();
    }
}

static void write_usb_reg(xsystem_switch_reg_num_t reg, xsystem_switch_reg_value_t value)
{
    if (!sswitch_reg_try_write(get_local_tile_id(), reg, value))
        __builtin_trap();
}

#ifndef XUD_SIM_XSIM
static xsystem_switch_reg_value_t read_usb_reg(xsystem_switch_reg_num_t reg)
{
    xsystem_switch_reg_value_t value;
    if (!sswitch_reg_try_read(get_local_tile_id(), reg, &value))
        __builtin_trap();
    return value;
}
#endif

static void enable_usb_port_mux(void)
{
    asm volatile ("csrsi %0, %1" ::
                  "i"(XS1_RV_CSR_X_XCORE_CTRL0_NUM), "i"(XS1_XCORE_CTRL0_USB_ENABLE_MASK) : "memory");
}

void XUD_HAL_ConfigurePorts(void)
{
    enable_usb_port_mux();
    port_enable(p_usb_clk);
    port_start_buffered(p_usb_txd, 32);
    port_start_buffered(p_usb_rxd, 32);
    port_enable(tx_readyout);
    port_enable(tx_readyin);
    port_enable(rx_rdy);
    port_enable(flag0_port);
    port_enable(flag1_port);

    clock_enable(tx_usb_clk);
    clock_enable(rx_usb_clk);
    clock_set_source_port(tx_usb_clk, p_usb_clk);
    clock_set_source_port(rx_usb_clk, p_usb_clk);
    port_set_invert(p_usb_clk);

    /* SETC delay encodings and the 600 MHz timing from the VX4A reference. */
    const unsigned sample_delay = 0x400f;
    const unsigned fall_delay = 0x8007;
    const unsigned rise_delay = 0x9007;
#ifdef XUD_SIM_XSIM
    const unsigned rx_delay = 0;
    const unsigned tx_rise_delay = 0;
    const unsigned tx_fall_delay = 5;
#else
    const unsigned rx_delay = 1;
    const unsigned tx_rise_delay = 1;
    const unsigned tx_fall_delay = 1;
#endif
    __builtin_riscv_xcore_setc(p_usb_clk, sample_delay);
    __builtin_riscv_xcore_setc(tx_usb_clk, rise_delay | (tx_rise_delay << 3));
    __builtin_riscv_xcore_setc(tx_usb_clk, fall_delay | (tx_fall_delay << 3));
    __builtin_riscv_xcore_setc(rx_usb_clk, rise_delay | (rx_delay << 3));
    __builtin_riscv_xcore_setc(rx_usb_clk, fall_delay | (rx_delay << 3));

    port_protocol_out_handshake(p_usb_txd, tx_readyin, tx_readyout, tx_usb_clk, 0);
    port_protocol_in_strobed_slave(p_usb_rxd, rx_rdy, rx_usb_clk);
    port_set_clock(flag1_port, rx_usb_clk);
    clock_start(tx_usb_clk);
    clock_start(rx_usb_clk);
}

void XUD_HAL_EnableUsb(unsigned pwrConfig)
{
    (void)pwrConfig;
    enable_usb_port_mux();

    /* The shim also needs its node clock enabled under xsim. */
    write_usb_reg(XS1_SSB_CSR_USB_CLK_DIV_NUM, XS1_USB_CLK_DIV_ENABLE_SET(0, 1));
#ifndef XUD_SIM_XSIM
    /* The PHY starts in power-down. */
    xsystem_switch_reg_value_t cfg4 = read_usb_reg(XS1_SSWITCH_USB_PHY_CFG4_NUM);
    write_usb_reg(XS1_SSWITCH_USB_PHY_CFG4_NUM, XS1_USB_PHY_CFG4_EX_PD_FUNC_SET(cfg4, 0));

    xsystem_switch_reg_value_t cfg2 = read_usb_reg(XS1_SSWITCH_USB_PHY_CFG2_NUM);
    cfg2 = XS1_USB_PHY_CFG2_PONRST_SET(cfg2, 1);
    cfg2 = XS1_USB_PHY_CFG2_UTMI_RESET_SET(cfg2, 0);
    write_usb_reg(XS1_SSWITCH_USB_PHY_CFG2_NUM, cfg2);

    xsystem_switch_reg_value_t cfg0 = read_usb_reg(XS1_SSWITCH_USB_PHY_CFG0_NUM);
    cfg0 = XS1_USB_PHY_CFG0_XTLSEL_SET(cfg0, XtlSelFromMhz(XUD_OSC_MHZ));
    /* PLL_EN resets to 0; enable it before waiting for the UTMI clock. */
    cfg0 = XS1_USB_PHY_CFG0_PLL_EN_SET(cfg0, 1);
    cfg0 = XS1_USB_PHY_CFG0_UTMI_SUSPENDM_SET(cfg0, 1);
    write_usb_reg(XS1_SSWITCH_USB_PHY_CFG0_NUM, cfg0);

    /* Wait for the UTMI clock before the manager touches the clocked ports. */
    for (unsigned edge = 0; edge < 4; ++edge)
    {
        port_set_trigger_in_equal(p_usb_clk, (edge & 1) ^ 1);
        (void)port_in(p_usb_clk);
    }
    port_clear_trigger_in(p_usb_clk);
#endif
}

static void set_peripheral_mode(unsigned xcvr, unsigned term, unsigned opmode, unsigned active)
{
    xsystem_switch_reg_value_t cfg = XS1_USB_PHY_CFG0_UTMI_XCVRSELECT_SET(0, xcvr);
    cfg = XS1_USB_PHY_CFG0_UTMI_TERMSELECT_SET(cfg, term);
    cfg = XS1_USB_PHY_CFG0_UTMI_OPMODE_SET(cfg, opmode);
    cfg = XS1_USB_PHY_CFG0_UTMI_SUSPENDM_SET(cfg, active);
    cfg = XS1_USB_PHY_CFG0_TXBITSTUFF_EN_SET(cfg, 1);
    cfg = XS1_USB_PHY_CFG0_PLL_EN_SET(cfg, 1);
    cfg = XS1_USB_PHY_CFG0_XTLSEL_SET(cfg, XtlSelFromMhz(XUD_OSC_MHZ));
    write_usb_reg(XS1_SSWITCH_USB_PHY_CFG0_NUM, cfg);
}

void XUD_HAL_EnterMode_PeripheralFullSpeed(void)
{
    set_peripheral_mode(1, 1, 0, 1);
}

void XUD_HAL_EnterMode_PeripheralChirp(void)
{
    set_peripheral_mode(0, 1, 2, 1);
}

void XUD_HAL_EnterMode_PeripheralHighSpeed(void)
{
    set_peripheral_mode(0, 0, 0, 1);
}

void XUD_HAL_EnterMode_PeripheralTestJTestK(void)
{
    set_peripheral_mode(0, 0, 2, 1);
}

void XUD_HAL_EnterMode_TristateDrivers(void)
{
    set_peripheral_mode(0, 0, 1, 1);
}

void XUD_HAL_SuspendPhy(void)
{
    set_peripheral_mode(1, 1, 0, 0);
}

void XUD_HAL_UnSuspendPhy(void)
{
    XUD_HAL_EnterMode_PeripheralFullSpeed();
}

void XUD_HAL_Mode_Signalling(void)
{
    port_reset(flag0_port);
    port_reset(flag1_port);
    write_usb_reg(XS1_SSWITCH_USB_SHIM_CFG_NUM, XS1_USB_SHIM_CFG_FLAG_MODE_SET(0, 1));
}

void XUD_HAL_Mode_DataTransfer(void)
{
    port_set_clock(flag0_port, rx_usb_clk);
    port_set_clock(flag1_port, rx_usb_clk);
    /* SETC pad-delay command: delay RXACTIVE by two core cycles. */
    __builtin_riscv_xcore_setc(flag1_port, 0x700f | (2 << 3));
    write_usb_reg(XS1_SSWITCH_USB_SHIM_CFG_NUM, XS1_USB_SHIM_CFG_FLAG_MODE_SET(0, 0));
}

XUD_LineState_t XUD_HAL_GetLineState(void)
{
    /* In signalling mode FLAG0 carries LINESTATE[0] and FLAG1 LINESTATE[1]. */
    unsigned dp = port_peek(flag0_port);
    unsigned dm = port_peek(flag1_port);
    return (XUD_LineState_t)((dp & 1) | ((dm & 1) << 1));
}

unsigned XUD_HAL_WaitForLineStateChange(XUD_LineState_t *currentLs, unsigned timeout)
{
    /* SELECT_RES installs a vector even for a guarded-off resource. */
    hwtimer_t timer = hwtimer_alloc();
    if (timer == 0)
        __builtin_trap();
    if (timeout != 0)
    {
        hwtimer_set_trigger_time(timer, hwtimer_get_time(timer) + timeout);
    }

    port_set_trigger_in_not_equal(flag0_port, *currentLs & 1);
    port_set_trigger_in_not_equal(flag1_port, (*currentLs >> 1) & 1);
    unsigned timed_out = 0;
    SELECT_RES(CASE_THEN(flag0_port, dp_changed),
               CASE_THEN(flag1_port, dm_changed),
               CASE_GUARD_THEN(timer, timeout != 0, expired))
    {
    dp_changed:
        (void)port_in(flag0_port);
        break;
    dm_changed:
        (void)port_in(flag1_port);
        break;
    expired:
        timed_out = 1;
        break;
    }

    /* Unbuffered C port triggers remain armed after an input. */
    port_clear_trigger_in(flag0_port);
    port_clear_trigger_in(flag1_port);
    hwtimer_free(timer);

    if (!timed_out)
        *currentLs = XUD_HAL_GetLineState();
    return timed_out;
}

void XUD_HAL_SetDeviceAddress(unsigned char address)
{
    XUD_SetCrcTableAddr(address);
}

/* The board may override the public weak hook to sense VBUS separately. */
unsigned int XUD_HAL_GetVBusState_(void)
{
    return 1u;
}
#endif
