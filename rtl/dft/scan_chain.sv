
`timescale 1ns/1ps

module scan_chain #(
    parameter WIDTH = 388
)(
    input  logic             clk,
    input  logic             rst,
    input  logic             scan_en,
    input  logic             scan_in,
    input  logic [WIDTH-1:0] d,
    output wire  [WIDTH-1:0] q,
    output wire              scan_out
);

    wire [WIDTH:0] scan_link;

    assign scan_link[0] = scan_in;
    assign scan_out = scan_link[WIDTH];

    genvar i;

    generate
        for (i = 0; i < WIDTH; i = i + 1)
        begin : GEN_SCAN

            scan_dff u_scan_dff (
                .clk     (clk),
                .rst     (rst),
                .d       (d[i]),
                .scan_en (scan_en),
                .scan_in (scan_link[i]),
                .q       (q[i])
            );

            assign scan_link[i+1] = q[i];

        end
    endgenerate

endmodule
