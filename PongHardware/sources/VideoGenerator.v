`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Engineer: Zachary Q. Murdock
// 
// Create Date: 11/30/2026 08:13:34 PM
// Design Name: Pong Hardware
// Module Name: VideoGenerator
// Project Name: CSE 525 Final Project
// Target Devices: Zybo Z7-20
// Tool Versions: Vivado 2026.1
// Description: Video generation module that generates an HDMI signal with all of the game elements
//////////////////////////////////////////////////////////////////////////////////

module VideoGenerator(
    // System clock pin (125 MHz)
    input  sys_clk_in,
    input  axi_clk_in,
    
    output[3:0] leds_out,
    
    // HDMI TX differential pins
    output[2:0] hdmi_tx_p,
    output[2:0] hdmi_tx_n,
    output      hdmi_tx_clk_p,
    output      hdmi_tx_clk_n,
    
    // AXI address bus pins
    input[7:0] address_in,
    input[7:0] byte_in,
    input      write_enable_in,
    
    output v_sync_interrupt_out
);
    // Define horizontal video timing parameters
    localparam HORIZONTAL_PIXELS      = 1280;
    localparam HORIZONTAL_FRONT_PORCH = 110;
    localparam HORIZONTAL_SYNC_WIDTH  = 40;
    localparam HORIZONTAL_BACK_PORCH  = 220;
    
    localparam HORIZONTAL_VIDEO_START = 0;
    localparam HORIZONTAL_VIDEO_END   = (HORIZONTAL_VIDEO_START + HORIZONTAL_PIXELS);
    localparam HORIZONTAL_SYNC_START  = (HORIZONTAL_VIDEO_END + HORIZONTAL_FRONT_PORCH);
    localparam HORIZONTAL_SYNC_END    = (HORIZONTAL_SYNC_START + HORIZONTAL_SYNC_WIDTH);
    localparam HORIZONTAL_END         = (HORIZONTAL_SYNC_END + HORIZONTAL_BACK_PORCH);
    
    // Define vertical video timing parameters
    localparam VERTICAL_LINES       = 720;
    localparam VERTICAL_FRONT_PORCH = 5;
    localparam VERTICAL_SYNC_WIDTH  = 5;
    localparam VERTICAL_BACK_PORCH  = 20;
    
    localparam VERTICAL_VIDEO_START = 0;
    localparam VERTICAL_VIDEO_END   = (VERTICAL_VIDEO_START + VERTICAL_LINES);
    localparam VERTICAL_SYNC_START  = (VERTICAL_VIDEO_END + VERTICAL_FRONT_PORCH);
    localparam VERTICAL_SYNC_END    = (VERTICAL_SYNC_START + VERTICAL_SYNC_WIDTH);
    localparam VERTICAL_END         = (VERTICAL_SYNC_END + VERTICAL_BACK_PORCH);
    
    // Define the video counter register sizes
    localparam HORIZONTAL_COUNTER_SIZE = ($clog2(HORIZONTAL_END));
    localparam VERTICAL_COUNTER_SIZE   = ($clog2(VERTICAL_END));

    // Pixel clock signals
    wire pixel_clk;
    wire pixel_clk_locked;
    reg  pixel_clk_reset = 1'b0; // Temporarily disable reset, will be used when full system reset support (if I decide to do that)

    // VGA pixel and timing signals
    reg[HORIZONTAL_COUNTER_SIZE:0] horizontal_counter = 0;
    reg[VERTICAL_COUNTER_SIZE:0]   vertical_counter   = 0;
    
    wire[23:0] pixel_color;
    reg[23:0]  video_pixel_color = {24{1'b0}};
    reg        h_sync            = 1'b0;
    reg        v_sync            = 1'b0;
    reg        video_active      = 1'b0;
    
    // Create an instance of the pixel clock generator
    PixelClockWizard pixel_clock_generator(
        .sys_clk_in(sys_clk_in),
        .reset(pixel_clk_reset),
        
        .pixel_clk_out(pixel_clk),
        .locked_out(pixel_clk_locked)
    );

    // Create an instance of the VGA to HDMI video converter
    HDMIConverter vga_to_hdmi_converter(
        .aRst(pixel_clk_reset),
        .vid_pData({video_pixel_color[23:16], video_pixel_color[7:0], video_pixel_color[15:8]}),
        .vid_pVDE(video_active),
        .vid_pHSync(h_sync),
        .vid_pVSync(v_sync),
        .PixelClk(pixel_clk),
    
        .TMDS_Data_p(hdmi_tx_p),
        .TMDS_Data_n(hdmi_tx_n),
        .TMDS_Clk_p(hdmi_tx_clk_p),
        .TMDS_Clk_n(hdmi_tx_clk_n)
    );
    
    // Create an instance of the pixel processor
    PixelProcessor #(
        .HORIZONTAL_REGISTER_SIZE(HORIZONTAL_COUNTER_SIZE),
        .VERTICAL_REGISTER_SIZE(VERTICAL_COUNTER_SIZE)
    ) pixel_processor(
        .sys_clk_in(sys_clk_in),
        .pixel_clk_in(pixel_clk),
        .axi_clk_in(axi_clk_in),
        
        .pixel_x_in(horizontal_counter),
        .pixel_y_in(vertical_counter),
        
        .pixel_color_out(pixel_color),
        .leds_out(leds_out),
        
        .address_in(address_in),
        .byte_in(byte_in),
        .write_enable_in(write_enable_in)
    );
    
    // Handle video timing generation
    always @(posedge(pixel_clk)) begin
        // TODO: Consider doing this only when pixel_clk_locked is true?
        
        // Update the pixel and line counter
        if (horizontal_counter >= (HORIZONTAL_END - 1)) begin
            // The end of the line has been reached, go to the next line
            horizontal_counter <= 0;
            vertical_counter <= (vertical_counter >= (VERTICAL_END - 1)) ? 0 : vertical_counter + 1;
        end else begin
            horizontal_counter <= horizontal_counter + 1;
            vertical_counter <= vertical_counter;
        end
        
        // Update the state of horizontal and vertical sync
        h_sync <= (horizontal_counter >= (HORIZONTAL_SYNC_START - 1) && horizontal_counter < (HORIZONTAL_SYNC_END - 1));
        v_sync <= (vertical_counter >= (VERTICAL_SYNC_START - 1) && vertical_counter < (VERTICAL_SYNC_END - 1));
        
        // Update the active video state
        video_active <= (horizontal_counter < HORIZONTAL_VIDEO_END && vertical_counter < VERTICAL_VIDEO_END);
    end
    
    // Handle pixel color selection
    always @(posedge(pixel_clk)) begin
        video_pixel_color <= (horizontal_counter < HORIZONTAL_VIDEO_END && vertical_counter < VERTICAL_VIDEO_END) ? pixel_color : {24{1'b0}};
    end
    
    // Constantly drive the interrupt output in
    assign v_sync_interrupt_out = v_sync;
endmodule
