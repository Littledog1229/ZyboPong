`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Engineer: Zachary Q. Murdock
// 
// Create Date: 12/06/2026 05:23:35 PM
// Design Name: PongHardware
// Module Name: IOController
// Project Name: CSE 525 Final Project
// Target Devices: Zybo Z7-20
// Tool Versions: Vivado 2026.1
// Description: 
//////////////////////////////////////////////////////////////////////////////////


module IOController(
    // System clock pin (125 MHz)
    input sys_clk_in,
    input axi_clk_in,
    
    // HDMI TX differential pins
    output[2:0] hdmi_tx_p,
    output[2:0] hdmi_tx_n,
    output      hdmi_tx_clk_p,
    output      hdmi_tx_clk_n,
    
    // LED pins
    output[3:0] led_out,
    
    // AXI address bus pins
    input[7:0] address_in,
    input[7:0] byte_in,
    input      write_enable_in,
    
    // Interrupt pins
    output v_sync_interrupt_out
);
    VideoGenerator video_generator(
        .sys_clk_in(sys_clk_in),
        .axi_clk_in(axi_clk_in),
        
        .leds_out(led_out),
        
        .hdmi_tx_p(hdmi_tx_p),
        .hdmi_tx_n(hdmi_tx_n),
        .hdmi_tx_clk_p(hdmi_tx_clk_p),
        .hdmi_tx_clk_n(hdmi_tx_clk_n),
        
        .address_in(address_in),
        .byte_in(byte_in),
        .write_enable_in(write_enable_in),
        
        .v_sync_interrupt_out(v_sync_interrupt_out)
    );

    /*LedDriver led_driver(
        .sys_clk_in(sys_clk_in),
        .axi_clk_in(axi_clk_in),
        
        .led_out(led_out),
        
        .address_in(address_in),
        .byte_in(byte_in),
        .write_enable(write_enable_in)
    );*/
endmodule
