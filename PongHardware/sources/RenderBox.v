`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Engineer: Zachary Q. Murdock
// 
// Create Date: 12/01/2026 01:14:58 AM
// Design Name: Pong Hardware
// Module Name: RenderBox
// Project Name: CSE 525 Final Project
// Target Devices: Zybo-20
// Tool Versions: Vivado 2026.1
// Description: Determines whether the current pixel is inside the specified area
//////////////////////////////////////////////////////////////////////////////////

module RenderBox #(
    parameter HORIZONTAL_REGISTER_SIZE = 0,
    parameter VERTICAL_REGISTER_SIZE = 0
) (
    input pixel_clk_in,

    input[HORIZONTAL_REGISTER_SIZE:0] pixel_x_in,
    input[VERTICAL_REGISTER_SIZE:0]   pixel_y_in,
    
    input[HORIZONTAL_REGISTER_SIZE:0] position_x_in,
    input[VERTICAL_REGISTER_SIZE:0]   position_y_in,
    
    input[9:0] size_x_in,
    input[9:0] size_y_in,
    
    output pixel_active_out
);
    reg pixel_active = 1'b0;

    always @(posedge(pixel_clk_in)) begin : pixel_checker
        // Define some local variables
        reg[HORIZONTAL_REGISTER_SIZE:0] end_x;
        reg[VERTICAL_REGISTER_SIZE:0]   end_y;
        
        reg is_inside_horizontal;
        reg is_inside_vertical;
        
        // Calculate the end of the box
        end_x = position_x_in + size_x_in;
        end_y = position_y_in + size_y_in;
    
        // Check to see if the pixel is inside the box
        is_inside_horizontal = pixel_x_in >= position_x_in && pixel_x_in < end_x;
        is_inside_vertical   = pixel_y_in >= position_y_in && pixel_y_in < end_y;
        
        // Update the active status of the pixel
        pixel_active <= is_inside_horizontal && is_inside_vertical;
    end
    
    assign pixel_active_out = pixel_active;
endmodule
