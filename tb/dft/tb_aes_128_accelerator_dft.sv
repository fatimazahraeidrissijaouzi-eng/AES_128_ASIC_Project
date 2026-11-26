`timescale 1ns/1ps

module tb_aes_128_accelerator_dft;

    localparam WIDTH = 388;

    logic clk;
    logic rst;
    logic start;

    logic [127:0] plaintext;
    logic [127:0] cipher_key;

    logic scan_en;
    logic scan_in;

    wire scan_out;
    wire [127:0] ciphertext;
    wire busy;
    wire done;

    wire [127:0] ref_ciphertext;
    wire ref_busy;
    wire ref_done;

    logic [WIDTH-1:0] pattern;
    logic [WIDTH-1:0] received;

    integer passed = 0;
    integer failed = 0;
    integer i;

    localparam [127:0] EXPECTED =
        128'h69c4e0d86a7b0430d8cdb78070b4c55a;

    // DFT accelerator
    aes_128_accelerator_dft dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .plaintext(plaintext),
        .cipher_key(cipher_key),
        .scan_en(scan_en),
        .scan_in(scan_in),
        .scan_out(scan_out),
        .ciphertext(ciphertext),
        .busy(busy),
        .done(done)
    );

    // Original accelerator
    aes_128_accelerator ref_dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .plaintext(plaintext),
        .cipher_key(cipher_key),
        .ciphertext(ref_ciphertext),
        .busy(ref_busy),
        .done(ref_done)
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
        start = 0;
        scan_en = 0;
        scan_in = 0;

        plaintext = 0;
        cipher_key = 0;
        received = '0;

        pattern = {97{4'b1010}};

        // TEST 1: Reset
        @(posedge clk);
        #1;

        check(
            dut.scan_q === {WIDTH{1'b0}},
            "DFT reset"
        );

        // TEST 2: AES normal mode
        @(negedge clk);

        rst = 0;

        plaintext =
            128'h00112233445566778899aabbccddeeff;

        cipher_key =
            128'h000102030405060708090a0b0c0d0e0f;

        start = 1;

        @(posedge clk);
        #1;

        check(
            busy === 1'b1,
            "AES busy signal"
        );

        @(negedge clk);
        start = 0;

        repeat (2) @(posedge clk);
        #1;

        check(
            done === 1'b1,
            "AES done signal"
        );

        check(
            ciphertext === EXPECTED,
            "AES known-answer test"
        );

        $display("EXPECTED   = %h", EXPECTED);
        $display("CIPHERTEXT = %h", ciphertext);

        // TEST 5: Original accelerator comparison
        check(
            {ciphertext, busy, done} ===
            {ref_ciphertext, ref_busy, ref_done},
            "Original AES comparison"
        );

        // TEST 6: Scan shift in
        for (i = WIDTH-1; i >= 0; i = i-1) begin

            @(negedge clk);

            scan_en = 1;
            scan_in = pattern[i];

            @(posedge clk);
            #1;

        end

        check(
            dut.scan_q === pattern,
            "Integrated scan shift in"
        );

        // TEST 7: Scan shift out
        for (i = WIDTH-1; i >= 0; i = i-1) begin

            @(negedge clk);

            scan_in = 0;
            received[i] = scan_out;

            @(posedge clk);
            #1;

        end

        check(
            received === pattern,
            "Integrated scan shift out"
        );

        // TEST 8: Chain cleared
        check(
            dut.scan_q === {WIDTH{1'b0}},
            "Integrated scan chain cleared"
        );

        // TEST 9: Reset after scan
        @(negedge clk);

        scan_en = 0;
        rst = 1;

        #1;

        check(
            dut.scan_q === {WIDTH{1'b0}},
            "Reset after scan mode"
        );

        // TEST 10: AES recovery
        @(negedge clk);

        rst = 0;
        start = 1;

        @(posedge clk);

        @(negedge clk);
        start = 0;

        repeat (2) @(posedge clk);
        #1;

        check(
            (ciphertext === EXPECTED) &&
            (done === 1'b1),
            "AES recovery after scan mode"
        );

        $display("--------------------------------");
        $display("SCAN WIDTH : %0d", WIDTH);
        $display("PASSED     : %0d", passed);
        $display("FAILED     : %0d", failed);
        $display("--------------------------------");

        if (failed == 0)
            $display("ALL AES DFT TESTS PASSED");
        else
            $fatal(1, "AES DFT TEST FAILED");

        $finish;

    end

endmodule