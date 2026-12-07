`timescale 1ns / 1ps

// TODO: Actually write this myself, thank you Gemini!!!!!! (I needed a proof-of-concept, nothing else was generated)
module axi4_lite_wonly_256b #(
    parameter integer C_S_AXI_DATA_WIDTH = 32,
    parameter integer C_S_AXI_ADDR_WIDTH = 8   // 2^8 = 256 bytes (0x00 to 0xFF)
) (
    input  wire                                S_AXI_ACLK,
    input  wire                                S_AXI_ARESETN, // Active-low synchronous/async reset

    // Write Address Channel (AW)
    input  wire [C_S_AXI_ADDR_WIDTH-1:0]       S_AXI_AWADDR,
    input  wire [2:0]                          S_AXI_AWPROT,
    input  wire                                S_AXI_AWVALID,
    output wire                                S_AXI_AWREADY,

    // Write Data Channel (W)
    input  wire [C_S_AXI_DATA_WIDTH-1:0]       S_AXI_WDATA,
    input  wire [(C_S_AXI_DATA_WIDTH/8)-1:0]   S_AXI_WSTRB,
    input  wire                                S_AXI_WVALID,
    output wire                                S_AXI_WREADY,

    // Write Response Channel (B)
    output wire [1:0]                          S_AXI_BRESP,
    output wire                                S_AXI_BVALID,
    input  wire                                S_AXI_BREADY,

    // Byte-level write notification port for downstream PL logic
    output reg                                 byte_we,
    output reg  [7:0]                          byte_addr,
    output reg  [7:0]                          byte_data
);

    localparam integer NUM_WORDS = (1 << C_S_AXI_ADDR_WIDTH) / 4; // 64 x 32-bit words = 256 bytes

    reg [31:0] mem [0:NUM_WORDS-1];

    reg        awready_r;
    reg        wready_r;
    reg        bvalid_r;
    reg [1:0]  bresp_r;

    reg [C_S_AXI_ADDR_WIDTH-1:0] awaddr_latched;
    reg        aw_captured;
    reg [31:0] wdata_latched;
    reg [3:0]  wstrb_latched;
    reg        w_captured;

    assign S_AXI_AWREADY = awready_r;
    assign S_AXI_WREADY  = wready_r;
    assign S_AXI_BVALID  = bvalid_r;
    assign S_AXI_BRESP   = bresp_r;

    integer i;
    wire [5:0] word_idx = awaddr_latched[7:2];

    always @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            awready_r      <= 1'b0;
            wready_r       <= 1'b0;
            bvalid_r       <= 1'b0;
            bresp_r        <= 2'b00; // OKAY
            awaddr_latched <= {C_S_AXI_ADDR_WIDTH{1'b0}};
            aw_captured    <= 1'b0;
            wdata_latched  <= 32'd0;
            wstrb_latched  <= 4'd0;
            w_captured     <= 1'b0;
            byte_we        <= 1'b0;
            byte_addr      <= 8'd0;
            byte_data      <= 8'd0;

            for (i = 0; i < NUM_WORDS; i = i + 1) begin
                mem[i] <= 32'd0;
            end
        end else begin
            byte_we <= 1'b0;

            // Accept address when no transaction is pending response
            if (!aw_captured && !bvalid_r) begin
                awready_r <= 1'b1;
                if (S_AXI_AWVALID && awready_r) begin
                    awaddr_latched <= S_AXI_AWADDR;
                    aw_captured    <= 1'b1;
                    awready_r      <= 1'b0;
                end
            end else begin
                awready_r <= 1'b0;
            end

            // Accept write data when no transaction is pending response
            if (!w_captured && !bvalid_r) begin
                wready_r <= 1'b1;
                if (S_AXI_WVALID && wready_r) begin
                    wdata_latched <= S_AXI_WDATA;
                    wstrb_latched <= S_AXI_WSTRB;
                    w_captured    <= 1'b1;
                    wready_r      <= 1'b0;
                end
            end else begin
                wready_r <= 1'b0;
            end

            // Commit write once both AW and W have been captured
            if (aw_captured && w_captured && !bvalid_r) begin
                for (i = 0; i < 4; i = i + 1) begin
                    if (wstrb_latched[i]) begin
                        mem[word_idx][i*8 +: 8] <= wdata_latched[i*8 +: 8];
                        byte_we                 <= 1'b1;
                        byte_addr               <= {awaddr_latched[7:2], i[1:0]};
                        byte_data               <= wdata_latched[i*8 +: 8];
                    end
                end
                bresp_r     <= 2'b00; // OKAY
                bvalid_r    <= 1'b1;
                aw_captured <= 1'b0;
                w_captured  <= 1'b0;
            end

            // Complete write response handshake
            if (bvalid_r && S_AXI_BREADY) begin
                bvalid_r <= 1'b0;
            end
        end
    end

endmodule