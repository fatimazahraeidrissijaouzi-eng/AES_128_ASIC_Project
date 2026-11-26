`timescale 1ns/1ps

module scan_chain_fault #(
    parameter WIDTH = 388
)(
    input logic clk,
    input logic rst,
    input logic scan_en,
    input logic scan_in,

    input logic [WIDTH-1:0] d,

    input logic fault_en,
    input logic fault_type,
    input integer fault_index,

    output wire [WIDTH-1:0] q,
    output wire scan_out
);

    wire [WIDTH:0] scan_link;

    assign scan_link[0] = scan_in;
    assign scan_out = scan_link[WIDTH];

    genvar i;

    generate
        for (i = 0; i < WIDTH; i = i + 1)
        begin : GEN_FAULT_SCAN

            scan_dff_fault u_scan_dff_fault (
                .clk(clk),
                .rst(rst),
                .d(d[i]),
                .scan_en(scan_en),
                .scan_in(scan_link[i]),

                .fault_en(
                    fault_en && (fault_index == i)
                ),

                .fault_type(fault_type),
                .q(q[i])
            );

            assign scan_link[i+1] = q[i];

        end
    endgenerate

endmodule