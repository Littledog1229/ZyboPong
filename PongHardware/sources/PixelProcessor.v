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
    input pixel_clk_in,
    
    input[HORIZONTAL_REGISTER_SIZE:0] pixel_x_in,
    input[VERTICAL_REGISTER_SIZE:0]   pixel_y_in,
    
    output[23:0] pixel_color_out
);
    localparam BACKGROUND_PIXEL_COLOR = {24{1'b0}};
    localparam GAME_ELEMENTS          = 3;
    
    reg[23:0] output_pixel_color = BACKGROUND_PIXEL_COLOR;
    
    // the '{} syntax from SystemVerilog is looking real good right now...
    wire[2:0] pixel_active_signals;
    reg[23:0] pixel_colors[0:2];
    
    // Loop counter variable (cant be declared as a local for some reason)
    integer i;
    
    // TODO: 7-Segment Score Displays
    
    // TODO: paddle position registers
    // TODO: ball position registers
    // TODO: score segment registers
    
    // TODO: Figure out the size of the ball (around half of what it is now)
    // TODO: Figure out the size of the paddles (halve the width, maybe take 50 pixels from the height?)
    // TODO: Position the paddles at the correct screen positions
    
    // Instantiate RenderBoxes for all of the game elements
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) ball_render_box (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(0),
        .position_y_in(0),
        
        .size_x_in(35),
        .size_y_in(35),
        
        .pixel_active_out(pixel_active_signals[0])
    );
    
    RenderBox #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_REGISTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_REGISTER_SIZE)
    ) red_paddle_render_box (
        .pixel_clk_in(pixel_clk_in),
        
        .pixel_x_in(pixel_x_in),
        .pixel_y_in(pixel_y_in),
        
        .position_x_in(400),
        .position_y_in(400),
        
        .size_x_in(50),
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
        
        .position_x_in(200),
        .position_y_in(200),
        
        .size_x_in(50),
        .size_y_in(250),
        
        .pixel_active_out(pixel_active_signals[2])
    );
    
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
        pixel_colors[0] = 24'hFFFFFF; // Ball color
        pixel_colors[1] = 24'hFF0000; // Red paddle color
        pixel_colors[2] = 24'h0000FF; // Blue paddle color
    end
endmodule
