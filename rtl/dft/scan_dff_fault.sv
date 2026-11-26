`timescale 1ns/1ps

module scan_dff_fault (
    input  logic clk,
    input  logic rst,
    input  logic d,
    input  logic scan_en,
    input  logic scan_in,

    input  logic fault_en,
    input  logic fault_type,

    output wire q
);

    wire q_internal;

    // Previously validated Scan Flip-Flop
    scan_dff u_scan_dff (
        .clk     (clk),
        .rst     (rst),
        .d       (d),
        .scan_en (scan_en),
        .scan_in (scan_in),
        .q       (q_internal)
    );

    // Fault injection model
    // fault_en = 0 : Normal operation
    // fault_en = 1 : Fault activated
    // fault_type = 0 : Stuck-at-0
    // fault_type = 1 : Stuck-at-1

    assign q = fault_en ? fault_type : q_internal;

endmodule