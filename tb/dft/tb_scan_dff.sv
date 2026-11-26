`timescale 1ns/1ps

module tb_scan_dff;

    logic clk;
    logic rst;
    logic d;
    logic scan_en;
    logic scan_in;
    logic q;

    integer passed = 0;
    integer failed = 0;

    scan_dff dut (
        .clk(clk),
        .rst(rst),
        .d(d),
        .scan_en(scan_en),
        .scan_in(scan_in),
        .q(q)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check(
        input logic expected,
        input string test_name
    );
        #1;

        if (q === expected) begin
            passed = passed + 1;
            $display("[PASS] %s", test_name);
        end
        else begin
            failed = failed + 1;
            $display(
                "[FAIL] %s Expected=%b Got=%b",
                test_name, expected, q
            );
        end
    endtask

    initial begin

        rst = 1;
        d = 0;
        scan_en = 0;
        scan_in = 0;

        @(posedge clk);
        check(0, "Reset");

        @(negedge clk);
        rst = 0;
        d = 1;
        scan_in = 0;

        @(posedge clk);
        check(1, "Normal mode - D=1");

        @(negedge clk);
        d = 0;
        scan_in = 1;

        @(posedge clk);
        check(0, "Normal mode - D=0");

        @(negedge clk);
        scan_en = 1;
        scan_in = 1;
        d = 0;

        @(posedge clk);
        check(1, "Scan mode - SI=1");

        @(negedge clk);
        scan_in = 0;
        d = 1;

        @(posedge clk);
        check(0, "Scan mode - SI=0");

        @(negedge clk);
        scan_en = 0;
        d = 1;

        @(posedge clk);
        check(1, "Return to normal mode");

        #2;
        rst = 1;

        check(0, "Asynchronous reset");

        $display("------------------------");
        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);
        $display("------------------------");

        if (failed == 0)
            $display("ALL SCAN DFF TESTS PASSED");
        else
            $fatal(1, "SCAN DFF TEST FAILED");

        $finish;

    end

endmodule