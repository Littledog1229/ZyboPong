`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Engineer: Zachary Q. Murdock
// 
// Create Date: 12/01/2026 01:48:58 AM
// Design Name: Pong Hardware
// Module Name: PixelProcessor
// Project Name: CSE 525 Final Project
// Target Devices: Zybo Z7-20
// Tool Versions: Vivado 2026.1
// Description: Determines which pixel the VideoGenerator should display to the screen
//////////////////////////////////////////////////////////////////////////////////

module PixelProcessor #(
    parameter HORIZONTAL_REGISTER_SIZE = 0,
    parameter VERTICAL_REGISTER_SIZE = 0
) (
    input sys_clk_in,
    input pixel_clk_in,
    input axi_clk_in,
    
    input[HORIZONTAL_REGISTER_SIZE:0] pixel_x_in,
    input[VERTICAL_REGISTER_SIZE:0]   pixel_y_in,
    
    output[23:0] pixel_color_out,
    output[3:0]  leds_out,
    
    // AXI address bus pins
    input[7:0] address_in,
    input[7:0] byte_in,
    input      write_enable_in
);
    localparam BACKGROUND_PIXEL_COLOR = {24{1'b0}};
    localparam GAME_ELEMENTS          = 10;
    
    reg[23:0] output_pixel_color = BACKGROUND_PIXEL_COLOR;
    
    // the '{} syntax from SystemVerilog is looking real good right now...
    wire[9:0] pixel_active_signals;
    reg[23:0] pixel_colors[0:9];
    
    // Loop counter variable (cant be declared as a local for some reason)
    integer i;
    
    // TODO: 7-Segment Score Displays
    
    reg[11:0] red_paddle_position_y  = 0;
    reg[11:0] blue_paddle_position_y = 0;

    reg[11:0] ball_position_x = (1280 / 2) - (20 / 2);
    reg[11:0] ball_position_y = (720 / 2) - (20 / 2);
    
    reg[6:0] red_score_lsd = 7'b0111111;
    reg[6:0] red_score_msd = 7'b0111111;
    reg[6:0] red_score_gsd = 7'b0111111;
    
    reg[6:0] blue_score_lsd = 7'b0111111;
    reg[6:0] blue_score_msd = 7'b0111111;
    reg[6:0] blue_score_gsd = 7'b0111111;
    
    reg[3:0] leds_out_state = 0;
    
    assign leds_out = leds_out_state;

    // TODO: Position the paddles at the correct screen positions
    
    // Instantiate RenderBoxes for all of the game elements
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) ball_render_box (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(ball_position_x),
        .position_y_in(ball_position_y),
        
        .size_x_in(20),
        .size_y_in(20),
        
        .pixel_active_out(pixel_active_signals[0])
    );
    
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) red_paddle_render_box (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(200),
        .position_y_in(red_paddle_position_y),
        
        .size_x_in(25),
        .size_y_in(250),
        
        .pixel_active_out(pixel_active_signals[1])
    );
    
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) blue_paddle_render_box (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(1280 - 200 - 25),
        .position_y_in(blue_paddle_position_y),
        
        .size_x_in(25),
        .size_y_in(250),
        
        .pixel_active_out(pixel_active_signals[2])
    );
    
    NumberSegment #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) red_score_segment_lsd (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(460),
        .position_y_in(10),
        
        .segments_state_in(red_score_lsd),
        
        .pixel_active_out(pixel_active_signals[3])
    );
    
    NumberSegment #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) red_score_segment_msd (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(520),
        .position_y_in(10),
        
        .segments_state_in(red_score_msd),
        
        .pixel_active_out(pixel_active_signals[4])
    );
    
    NumberSegment #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) red_score_segment_gsd (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(580),
        .position_y_in(10),
        
        .segments_state_in(red_score_gsd),
        
        .pixel_active_out(pixel_active_signals[5])
    );
    
    NumberSegment #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) blue_score_segment_lsd (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(650),
        .position_y_in(10),
        
        .segments_state_in(blue_score_lsd),
        
        .pixel_active_out(pixel_active_signals[6])
    );
    
    NumberSegment #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) blue_score_segment_msd (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(770),
        .position_y_in(10),
        
        .segments_state_in(blue_score_msd),
        
        .pixel_active_out(pixel_active_signals[7])
    );
    
    NumberSegment #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) blue_score_segment_gsd (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(710),
        .position_y_in(10),
        
        .segments_state_in(blue_score_gsd),
        
        .pixel_active_out(pixel_active_signals[8])
    );
    
    FieldBackground #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) field_background (
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .pixel_active_out(pixel_active_signals[9])
    );
    
    // Attempt to update the position of game elements
    always @(negedge(axi_clk_in)) begin
        // Update the X position of the ball
        ball_position_x <= (write_enable_in) ? {
            (address_in == 8'h01) ? byte_in[3:0] : ball_position_x[11:8],
            (address_in == 8'h00) ? byte_in[7:0] : ball_position_x[7:0]
        } : ball_position_x;
        leds_out_state <= (write_enable_in && (address_in == 8'h00)) ? byte_in[3:0] : leds_out_state;
        
        // Update the Y position of the ball
        ball_position_y <= (write_enable_in) ? {
            (address_in == 8'h03) ? byte_in[3:0] : ball_position_y[11:8],
            (address_in == 8'h02) ? byte_in[7:0] : ball_position_y[7:0]
        } : ball_position_y;
            
        // Update the Y position of the red paddle
        red_paddle_position_y <= (write_enable_in) ? {
            (address_in == 8'h05) ? byte_in[3:0] : red_paddle_position_y[11:8],
            (address_in == 8'h04) ? byte_in[7:0] : red_paddle_position_y[7:0]
        } : red_paddle_position_y;
        
        // Update the Y position of the red paddle
        blue_paddle_position_y <= (write_enable_in) ? {
            (address_in == 8'h07) ? byte_in[3:0] : blue_paddle_position_y[11:8],
            (address_in == 8'h06) ? byte_in[7:0] : blue_paddle_position_y[7:0]
        } : blue_paddle_position_y;
        
        // Update the color of the ball
        pixel_colors[0] <= (write_enable_in) ? {
            (address_in == 8'h08) ? byte_in[7:0] : pixel_colors[0][23:16],
            (address_in == 8'h09) ? byte_in[7:0] : pixel_colors[0][15:8],
            (address_in == 8'h0A) ? byte_in[7:0] : pixel_colors[0][7:0]
        } : pixel_colors[0];
        
        // Update the segment display values
        red_score_lsd <= (write_enable_in) ? {
            (address_in == 8'h0B) ? byte_in[6:0] : red_score_lsd
        } : red_score_lsd;
        
        red_score_msd <= (write_enable_in) ? {
            (address_in == 8'h0C) ? byte_in[6:0] : red_score_msd
        } : red_score_msd;
        
        red_score_gsd <= (write_enable_in) ? {
            (address_in == 8'h0D) ? byte_in[6:0] : red_score_gsd
        } : red_score_gsd;
        
        blue_score_lsd <= (write_enable_in) ? {
            (address_in == 8'h0E) ? byte_in[6:0] : blue_score_lsd
        } : blue_score_lsd;
        
        blue_score_msd <= (write_enable_in) ? {
            (address_in == 8'h0F) ? byte_in[6:0] : blue_score_msd
        } : blue_score_msd;
        
        blue_score_gsd <= (write_enable_in) ? {
            (address_in == 8'h10) ? byte_in[6:0] : blue_score_gsd
        } : blue_score_gsd;
    end
    
    // Select which pixel should be rendered to the screen
    always @(posedge(pixel_clk_in)) begin : pixel_processor
        // Default to the background color
        reg[23:0] current_pixel_color;
        current_pixel_color = BACKGROUND_PIXEL_COLOR;
        
        // Iterate through the game elements and choose
        for (i = (GAME_ELEMENTS - 1); i >= 0; i = i - 1) begin
            if (pixel_active_signals[i] == 1'b1) begin
                // Set the current pixel color to the color at this location
                current_pixel_color = pixel_colors[i];
            end
        end
        
        // Set the output pixel color to the calculated pixel color
        output_pixel_color <= current_pixel_color;
    end
    
    // Drive the pixel color passed to higher-level modules
    assign pixel_color_out = output_pixel_color;
    
    // Assign the initial pixel colors for the game elements
    initial begin
        pixel_colors[0] = 24'h888888; // Ball color
        pixel_colors[1] = 24'hFF0000; // Red paddle color
        pixel_colors[2] = 24'h0000FF; // Blue paddle color
        pixel_colors[3] = 24'hFF0000; // Red Segment Least Significant Digit (LSD)
        pixel_colors[4] = 24'hFF0000; // Red Segment Middle Significant Digit (LSD)
        pixel_colors[5] = 24'hFF0000; // Red Segment Most Significant Digit (LSD)
        pixel_colors[6] = 24'h0000FF; // Blue Segment Least Significant Digit (LSD)
        pixel_colors[7] = 24'h0000FF; // Blue Segment Middle Significant Digit (LSD)
        pixel_colors[8] = 24'h0000FF; // Blue Segment Most Significant Digit (LSD)
        pixel_colors[9] = 24'h444444; // Background Field color
    end
endmodule
