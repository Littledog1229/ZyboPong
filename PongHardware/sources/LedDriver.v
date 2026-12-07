`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/06/2026 05:00:02 PM
// Design Name: 
// Module Name: LedDriver
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
//////////////////////////////////////////////////////////////////////////////////

module LedDriver(
    input sys_clk_in,
    input axi_clk_in,
    
    output[3:0] led_out,
    
    input[7:0] address_in,
    input[7:0] byte_in,
    input      write_enable
);
    reg[3:0] led_state = 4'h0;
    
    always @(negedge(axi_clk_in)) begin
        led_state <= (write_enable && (address_in == 8'h08)) ? byte_in[3:0] : led_state;
    end
    
    assign led_out = led_state;
endmodule
