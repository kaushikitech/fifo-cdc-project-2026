`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.12.2026 18:15:12
// Design Name: 
// Module Name: async_fifo
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
)(
    input  wire                  wr_clk,
    input  wire                  rd_clk,
    input  wire                  rst_n,

    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] wr_data,
    output reg                  full,

    input  wire                  rd_en,
    output wire [DATA_WIDTH-1:0] rd_data,
    output reg                  empty
);

    // Pointer width = Address width + 1
    localparam PTR_WIDTH = ADDR_WIDTH + 1;
    // Synchronized resets for both clock domains
wire wr_rst_n;
wire rd_rst_n;

    // Binary pointers
    reg [PTR_WIDTH-1:0] wr_ptr_bin;
    reg [PTR_WIDTH-1:0] rd_ptr_bin;

    // Gray-code pointers
    // Registered Gray-code pointers
reg [PTR_WIDTH-1:0] wr_ptr_gray;
reg [PTR_WIDTH-1:0] rd_ptr_gray;

    // Synchronized pointers
    wire [PTR_WIDTH-1:0] rd_ptr_gray_sync;
    wire [PTR_WIDTH-1:0] wr_ptr_gray_sync;

    // Next pointer values
    wire [PTR_WIDTH-1:0] wr_ptr_bin_next;
    wire [PTR_WIDTH-1:0] rd_ptr_bin_next;

    wire [PTR_WIDTH-1:0] wr_ptr_gray_next;
    wire [PTR_WIDTH-1:0] rd_ptr_gray_next;

    // Pointer increment
    assign wr_ptr_bin_next =
        wr_ptr_bin + ((wr_en && !full) ? 1'b1 : 1'b0);

    assign rd_ptr_bin_next =
        rd_ptr_bin + ((rd_en && !empty) ? 1'b1 : 1'b0);

    // Next Gray pointers
    assign wr_ptr_gray_next =
        wr_ptr_bin_next ^ (wr_ptr_bin_next >> 1);

    assign rd_ptr_gray_next =
        rd_ptr_bin_next ^ (rd_ptr_bin_next >> 1);

   // Write pointer and Gray pointer registers
always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin
        wr_ptr_bin  <= 0;
        wr_ptr_gray <= 0;
    end
    else begin
        wr_ptr_bin  <= wr_ptr_bin_next;
        wr_ptr_gray <= wr_ptr_gray_next;
    end
end

// Read pointer and Gray pointer registers
always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin
        rd_ptr_bin  <= 0;
        rd_ptr_gray <= 0;
    end
    else begin
        rd_ptr_bin  <= rd_ptr_bin_next;
        rd_ptr_gray <= rd_ptr_gray_next;
    end
end
    // Reset synchronizer for write clock domain
reset_synchronizer write_reset_sync (
    .clk(wr_clk),
    .async_rst_n(rst_n),
    .sync_rst_n(wr_rst_n)
);

// Reset synchronizer for read clock domain
reset_synchronizer read_reset_sync (
    .clk(rd_clk),
    .async_rst_n(rst_n),
    .sync_rst_n(rd_rst_n)
);

    // Synchronize read pointer into write clock domain
    synchronizer #(
        .WIDTH(PTR_WIDTH)
    ) sync_read_pointer (
        .clk(wr_clk),
        .rst_n(wr_rst_n),
        .async_in(rd_ptr_gray),
        .sync_out(rd_ptr_gray_sync)
    );

    // Synchronize write pointer into read clock domain
    synchronizer #(
        .WIDTH(PTR_WIDTH)
    ) sync_write_pointer (
        .clk(rd_clk),
        .rst_n(rd_rst_n),
        .async_in(wr_ptr_gray),
        .sync_out(wr_ptr_gray_sync)
    );

    // FIFO memory
    fifo_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) fifo_mem (
        .wr_clk(wr_clk),
        .wr_en(wr_en && !full),
        .wr_addr(wr_ptr_bin[ADDR_WIDTH-1:0]),
        .wr_data(wr_data),
        .rd_addr(rd_ptr_bin[ADDR_WIDTH-1:0]),
        .rd_data(rd_data)
    );
    // Full flag generation
always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n)
        full <= 1'b0;
    else
        full <= (wr_ptr_gray_next ==
                {~rd_ptr_gray_sync[PTR_WIDTH-1:PTR_WIDTH-2],
                  rd_ptr_gray_sync[PTR_WIDTH-3:0]});
end

// Empty flag generation
always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n)
        empty <= 1'b1;
    else
        empty <= (rd_ptr_gray_next == wr_ptr_gray_sync);
end

endmodule