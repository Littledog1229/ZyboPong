`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Engineer: Zachary Q. Murdock
// 
// Create Date: 12/07/2026 09:54:04 PM
// Design Name: PongHardware
// Module Name: NumberSegment
// Project Name: CSE 525 Final Project
// Target Devices: Zybo Z7-20
// Tool Versions: Vivado 2026.1
// Description: 
//////////////////////////////////////////////////////////////////////////////////

module NumberSegment #(
    parameter HORIZONTAL_REGISTER_SIZE = 0,
    parameter VERTICAL_REGISTER_SIZE = 0
) (
    input pixel_clk_in,
    
    input[HORIZONTAL_REGISTER_SIZE:0] pixel_x_in,
    input[VERTICAL_REGISTER_SIZE:0]   pixel_y_in,
    
    input[HORIZONTAL_REGISTER_SIZE:0] position_x_in,
    input[VERTICAL_REGISTER_SIZE:0]   position_y_in,
    
    input[6:0] segments_state_in,
    
    output pixel_active_out
);
    localparam TOTAL_SIZE_X = 50;
    localparam TOTAL_SIZE_Y = 100;
    
    localparam SEGMENT_THICKNESS = 4;
    localparam SEGMENT_LENGTH_X = TOTAL_SIZE_X - (SEGMENT_THICKNESS * 2);
    localparam SEGMENT_LENGTH_Y = (TOTAL_SIZE_Y / 2) - (SEGMENT_THICKNESS * 3 / 2);
    
    wire[6:0] segment_pixel_active;
    reg       pixel_active;
    wire      temp_active;
    
    // Create RenderBoxes for the segments
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) top_segment (
        .pixel_clk_in(pixel_clk_in),

        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(position_x_in + SEGMENT_THICKNESS),
        .position_y_in(position_y_in),
        
        .size_x_in(SEGMENT_LENGTH_X),
        .size_y_in(SEGMENT_THICKNESS),
        
        .pixel_active_out(segment_pixel_active[0])
    );
    
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) top_right_segment (
        .pixel_clk_in(pixel_clk_in),

        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(position_x_in + SEGMENT_THICKNESS + SEGMENT_LENGTH_X),
        .position_y_in(position_y_in + SEGMENT_THICKNESS),
        
        .size_x_in(SEGMENT_THICKNESS),
        .size_y_in(SEGMENT_LENGTH_Y),
        
        .pixel_active_out(segment_pixel_active[1])
    );
    
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) bottom_right_segment (
        .pixel_clk_in(pixel_clk_in),

        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(position_x_in + SEGMENT_THICKNESS + SEGMENT_LENGTH_X),
        .position_y_in(position_y_in + (2 * SEGMENT_THICKNESS) + SEGMENT_LENGTH_Y),
        
        .size_x_in(SEGMENT_THICKNESS),
        .size_y_in(SEGMENT_LENGTH_Y),
        
        .pixel_active_out(segment_pixel_active[2])
    );
    
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) bottom_segment (
        .pixel_clk_in(pixel_clk_in),

        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(position_x_in + SEGMENT_THICKNESS),
        .position_y_in(position_y_in + (SEGMENT_THICKNESS * 2) + (SEGMENT_LENGTH_Y * 2)),
        
        .size_x_in(SEGMENT_LENGTH_X),
        .size_y_in(SEGMENT_THICKNESS),
        
        .pixel_active_out(segment_pixel_active[3])
    );
    
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) bottom_left_segment (
        .pixel_clk_in(pixel_clk_in),

        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(position_x_in),
        .position_y_in(position_y_in + (SEGMENT_THICKNESS * 2) + SEGMENT_LENGTH_Y),
        
        .size_x_in(SEGMENT_THICKNESS),
        .size_y_in(SEGMENT_LENGTH_Y),
        
        .pixel_active_out(segment_pixel_active[4])
    );
    
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) top_left_segment (
        .pixel_clk_in(pixel_clk_in),

        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(position_x_in),
        .position_y_in(position_y_in + SEGMENT_THICKNESS),
        
        .size_x_in(SEGMENT_THICKNESS),
        .size_y_in(SEGMENT_LENGTH_Y),
        
        .pixel_active_out(segment_pixel_active[5])
    );
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) middle_segment (
        .pixel_clk_in(pixel_clk_in),

        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(position_x_in + SEGMENT_THICKNESS),
        .position_y_in(position_y_in + SEGMENT_THICKNESS + SEGMENT_LENGTH_Y),
        
        .size_x_in(SEGMENT_LENGTH_X),
        .size_y_in(SEGMENT_THICKNESS),
        
        .pixel_active_out(segment_pixel_active[6])
    );
    
    // Combine the active segment state
    integer i;
    always @(*) begin
        // Initialize pixel_active so it doesn't get latched
        pixel_active = 1'b0;
    
        for (i = 0; i < 7; i = i + 1) begin
            pixel_active = (segments_state_in[i] && segment_pixel_active[i]) ? 1'b1 : pixel_active;
        end
    end
    
    // Output the pixel active state
    assign pixel_active_out = pixel_active;
    
endmodule
