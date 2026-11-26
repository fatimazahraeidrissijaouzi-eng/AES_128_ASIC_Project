`timescale 1ns/1ps

module scan_dff (
    input  logic clk,
    input  logic rst,
    input  logic d,
    input  logic scan_en,
    input  logic scan_in,
    output logic q
);

    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            q <= 1'b0;
        else if (scan_en)
            q <= scan_in;
        else
            q <= d;
    end

endmodule