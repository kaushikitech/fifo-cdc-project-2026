`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.12.2026 18:14:06
// Design Name: 
// Module Name: gray_code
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



module gray_code #(
    parameter WIDTH = 5
)(
    input  wire [WIDTH-1:0] binary_in,
    output wire [WIDTH-1:0] gray_out,
    output wire [WIDTH-1:0] binary_out
);

    // Binary to Gray code
    assign gray_out = binary_in ^ (binary_in >> 1);

    // Gray code to Binary
    assign binary_out[WIDTH-1] = gray_out[WIDTH-1];

    genvar i;
    generate
        for (i = WIDTH-2; i >= 0; i = i-1) begin : gray_to_binary
            assign binary_out[i] = binary_out[i+1] ^ gray_out[i];
        end
    endgenerate

endmodule
