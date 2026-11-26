`timescale 1ns/1ps

module tb_scan_chain;

    localparam WIDTH = 388;

    logic clk;
    logic rst;
    logic scan_en;
    logic scan_in;

    logic [WIDTH-1:0] d;
    wire  [WIDTH-1:0] q;
    wire scan_out;

    logic [WIDTH-1:0] pattern;
    logic [WIDTH-1:0] received;

    integer passed = 0;
    integer failed = 0;
    integer i;

    scan_chain #(
        .WIDTH(WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .scan_en(scan_en),
        .scan_in(scan_in),
        .d(d),
        .q(q),
        .scan_out(scan_out)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check(
        input logic condition,
        input string test_name
    );
        if (condition === 1'b1) begin
            passed = passed + 1;
            $display("[PASS] %s", test_name);
        end
        else begin
            failed = failed + 1;
            $display("[FAIL] %s", test_name);
        end
    endtask

    initial begin

        rst = 1;
        scan_en = 0;
        scan_in = 0;
        d = '0;
        received = '0;

        pattern = {97{4'b1010}};

        // TEST 1: Reset
        @(posedge clk);
        #1;
        check(q === {WIDTH{1'b0}}, "Reset");

        // TEST 2: Parallel capture
        @(negedge clk);
        rst = 0;
        scan_en = 0;
        d = pattern;

        @(posedge clk);
        #1;
        check(q === pattern, "Parallel capture");

        // TEST 3: Scan shift out
        for (i = WIDTH-1; i >= 0; i = i-1) begin
            @(negedge clk);
            scan_en = 1;
            scan_in = 0;
            received[i] = scan_out;

            @(posedge clk);
            #1;
        end

        check(received === pattern, "Scan shift out");

        // TEST 4: Chain cleared
        check(q === {WIDTH{1'b0}}, "Chain cleared");

        // TEST 5: Scan shift in
        for (i = WIDTH-1; i >= 0; i = i-1) begin
            @(negedge clk);
            scan_in = pattern[i];

            @(posedge clk);
            #1;
        end

        check(q === pattern, "Scan shift in");

        // TEST 6: Return to normal mode
        @(negedge clk);
        scan_en = 0;
        d = '1;

        @(posedge clk);
        #1;
        check(q === {WIDTH{1'b1}}, "Normal mode");

        // TEST 7: Final reset
        @(negedge clk);
        rst = 1;

        #1;
        check(q === {WIDTH{1'b0}}, "Final reset");

        $display("------------------------------");
        $display("SCAN CHAIN WIDTH : %0d", WIDTH);
        $display("PASSED           : %0d", passed);
        $display("FAILED           : %0d", failed);
        $display("------------------------------");

        if (failed == 0)
            $display("ALL SCAN CHAIN TESTS PASSED");
        else
            $fatal(1, "SCAN CHAIN TEST FAILED");

        $finish;

    end

endmodule