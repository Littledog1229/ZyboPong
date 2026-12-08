`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Engineer: Zachary Q. Murdock
// 
// Create Date: 12/07/2026 11:44:35 PM
// Design Name: PongHardware
// Module Name: FieldBackground
// Project Name: CSE 525 Final Project
// Target Devices: Zybo Z7-20
// Tool Versions: Vivado 2026.1
// Description: 
//////////////////////////////////////////////////////////////////////////////////

module FieldBackground #(
    parameter HORIZONTAL_REGISTER_SIZE = 0,
    parameter VERTICAL_REGISTER_SIZE = 0
) (
    input[HORIZONTAL_REGISTER_SIZE:0] pixel_x_in,
    input[VERTICAL_REGISTER_SIZE:0]   pixel_y_in,
    
    output pixel_active_out
);
    reg pixel_active;

    always @(*) begin
        // Reset the pixel active state
        pixel_active = 1'b0;
        
        // Draw the track line for the red paddle
        if (pixel_x_in >= 212 && pixel_x_in <= (212 + 3)) begin
            pixel_active = 1'b1;
        end
        
        // Draw the dashed line in the center of the screen
        if (pixel_x_in >= ((1280 / 2) - 3) && pixel_x_in <= ((1280 / 2) + 3)) begin
            pixel_active = !pixel_y_in[4];
        end
        
        // Draw the track line for the blue paddle
        if (pixel_x_in >= 1067 && pixel_x_in <= (1067 + 3)) begin
            pixel_active = 1'b1;
        end
    end

    assign pixel_active_out = pixel_active;
endmodule
