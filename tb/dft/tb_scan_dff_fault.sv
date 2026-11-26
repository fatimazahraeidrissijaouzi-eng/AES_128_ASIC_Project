`timescale 1ns/1ps

module tb_scan_dff_fault;

    logic clk;
    logic rst;
    logic d;
    logic scan_en;
    logic scan_in;

    logic fault_en;
    logic fault_type;

    wire q;
    wire q_ref;

    integer passed = 0;
    integer failed = 0;

    // Fault-injected Scan Flip-Flop
    scan_dff_fault dut (
        .clk(clk),
        .rst(rst),
        .d(d),
        .scan_en(scan_en),
        .scan_in(scan_in),
        .fault_en(fault_en),
        .fault_type(fault_type),
        .q(q)
    );

    // Fault-free reference
    scan_dff ref_dut (
        .clk(clk),
        .rst(rst),
        .d(d),
        .scan_en(scan_en),
        .scan_in(scan_in),
        .q(q_ref)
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
        d = 0;
        scan_en = 0;
        scan_in = 0;
        fault_en = 0;
        fault_type = 0;

        // TEST 1: Reset
        @(posedge clk);
        #1;
        check(q === 1'b0, "Reset");

        // TEST 2: Normal operation D=1
        @(negedge clk);
        rst = 0;
        d = 1;

        @(posedge clk);
        #1;
        check(
            (q === 1'b1) &&
            (q === q_ref),
            "Normal operation D=1"
        );

        // TEST 3: Stuck-at-0
        @(negedge clk);
        fault_en = 1;
        fault_type = 0;
        d = 1;

        @(posedge clk);
        #1;
        check(
            q === 1'b0,
            "Stuck-at-0 injection"
        );

        // TEST 4: SA0 detection
        check(
            (q === 1'b0) &&
            (q_ref === 1'b1),
            "Stuck-at-0 detected"
        );

        // TEST 5: SA0 masked
        @(negedge clk);
        d = 0;

        @(posedge clk);
        #1;
        check(
            (q === 1'b0) &&
            (q_ref === 1'b0),
            "Stuck-at-0 masked"
        );

        // TEST 6: Stuck-at-1
        @(negedge clk);
        fault_type = 1;
        d = 0;

        @(posedge clk);
        #1;
        check(
            q === 1'b1,
            "Stuck-at-1 injection"
        );

        // TEST 7: SA1 detection
        check(
            (q === 1'b1) &&
            (q_ref === 1'b0),
            "Stuck-at-1 detected"
        );

        // TEST 8: SA1 masked
        @(negedge clk);
        d = 1;

        @(posedge clk);
        #1;
        check(
            (q === 1'b1) &&
            (q_ref === 1'b1),
            "Stuck-at-1 masked"
        );

        // TEST 9: SA0 in scan mode
        @(negedge clk);
        scan_en = 1;
        scan_in = 1;
        fault_type = 0;

        @(posedge clk);
        #1;
        check(
            (q === 1'b0) &&
            (q_ref === 1'b1),
            "Scan mode SA0 detected"
        );

        // TEST 10: SA1 in scan mode
        @(negedge clk);
        scan_in = 0;
        fault_type = 1;

        @(posedge clk);
        #1;
        check(
            (q === 1'b1) &&
            (q_ref === 1'b0),
            "Scan mode SA1 detected"
        );

        // TEST 11: Fault disabled
        @(negedge clk);
        fault_en = 0;
        scan_in = 1;

        @(posedge clk);
        #1;
        check(
            (q === 1'b1) &&
            (q === q_ref),
            "Fault disabled"
        );

        // TEST 12: Functional recovery
        @(negedge clk);
        scan_en = 0;
        d = 0;

        @(posedge clk);
        #1;
        check(
            (q === 1'b0) &&
            (q === q_ref),
            "Functional recovery"
        );

        $display("--------------------------------");
        $display("FAULT MODEL : STUCK-AT");
        $display("PASSED      : %0d", passed);
        $display("FAILED      : %0d", failed);
        $display("--------------------------------");

        if (failed == 0)
            $display("ALL FAULT INJECTION TESTS PASSED");
        else
            $fatal(1, "FAULT INJECTION TEST FAILED");

        $finish;

    end

endmodule