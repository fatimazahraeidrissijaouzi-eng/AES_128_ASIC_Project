`timescale 1ns/1ps

module tb_atpg_patterns;

    localparam WIDTH = 388;
    localparam TOTAL_FAULTS = 2 * WIDTH;

    logic clk;
    logic rst;
    logic scan_en;
    logic scan_in;

    logic fault_en;
    logic fault_type;

    integer fault_index;

    logic [WIDTH-1:0] d;

    logic [WIDTH-1:0] patterns [0:1];

    wire [WIDTH-1:0] q;
    wire [WIDTH-1:0] q_ref;

    wire scan_out;
    wire scan_out_ref;

    integer tested = 0;
    integer detected = 0;
    integer undetected = 0;

    integer detected_sa0 = 0;
    integer detected_sa1 = 0;

    integer p;
    integer i;
    integer k;

    integer report_file;

    logic fault_detected;

    real fault_coverage;

    // Fault-injected scan chain

    scan_chain_fault #(
        .WIDTH(WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .scan_en(scan_en),
        .scan_in(scan_in),
        .d(d),
        .fault_en(fault_en),
        .fault_type(fault_type),
        .fault_index(fault_index),
        .q(q),
        .scan_out(scan_out)
    );

    // Fault-free reference

    scan_chain #(
        .WIDTH(WIDTH)
    ) ref_dut (
        .clk(clk),
        .rst(rst),
        .scan_en(scan_en),
        .scan_in(scan_in),
        .d(d),
        .q(q_ref),
        .scan_out(scan_out_ref)
    );

    initial clk = 0;

    always #5 clk = ~clk;

    initial begin

        rst = 1;
        scan_en = 0;
        scan_in = 0;

        fault_en = 0;
        fault_type = 0;
        fault_index = 0;

        d = '0;

        // Load Python-generated patterns

        $readmemb(
            "reports/dft/test_patterns.mem",
            patterns
        );

        $display("--------------------------------");
        $display("PYTHON TEST PATTERN VALIDATION");
        $display("--------------------------------");

        // Validate imported patterns

        if (patterns[0] !== {WIDTH{1'b1}})
            $fatal(1, "P001 is incorrect");

        $display("[PASS] P001: 388 ones");

        if (patterns[1] !== {WIDTH{1'b0}})
            $fatal(1, "P002 is incorrect");

        $display("[PASS] P002: 388 zeros");

        // Create validation report

        report_file = $fopen(
            "reports/dft/atpg_validation.csv",
            "w"
        );

        if (report_file == 0)
            $fatal(1, "Cannot create report");

        $fdisplay(
            report_file,
            "Pattern_ID,Fault_Index,Fault_Type,Detected"
        );

        // Test both imported patterns

        for (p = 0; p < 2; p = p + 1) begin

            for (i = 0; i < WIDTH; i = i + 1)
            begin

                // Reset chains

                @(negedge clk);

                rst = 1;
                scan_en = 0;
                scan_in = 0;
                fault_en = 0;

                @(posedge clk);

                // Activate selected fault

                @(negedge clk);

                rst = 0;
                fault_en = 1;
                fault_index = i;
                fault_type = p;

                // Apply imported pattern

                d = patterns[p];

                @(posedge clk);
                #1;

                fault_detected = 0;

                // Observe serial scan output

                for (k = 0; k < WIDTH; k = k + 1)
                begin

                    @(negedge clk);

                    scan_en = 1;
                    scan_in = 0;

                    #1;

                    if (
                        ((scan_out_ref === 1'b0) &&
                         (scan_out === 1'b1)) ||
                        ((scan_out_ref === 1'b1) &&
                         (scan_out === 1'b0))
                    )
                        fault_detected = 1;

                    @(posedge clk);
                    #1;

                end

                tested = tested + 1;

                if (fault_detected) begin

                    detected = detected + 1;

                    if (p == 0)
                        detected_sa0 =
                            detected_sa0 + 1;
                    else
                        detected_sa1 =
                            detected_sa1 + 1;

                end
                else begin

                    undetected = undetected + 1;

                    $display(
                        "[UNDETECTED] Bit=%0d SA%0d",
                        i, p
                    );

                end

                $fdisplay(
                    report_file,
                    "P00%0d,%0d,SA%0d,%0d",
                    p+1, i, p, fault_detected
                );

                if ((tested % 100) == 0)
                    $display(
                        "Progress: %0d / %0d",
                        tested, TOTAL_FAULTS
                    );

            end

        end

        fault_en = 0;

        fault_coverage =
            (100.0 * detected) / TOTAL_FAULTS;

        $display("--------------------------------");
        $display("PATTERN VALIDATION RESULTS");
        $display("--------------------------------");

        $display("PATTERNS LOADED : 2");
        $display("SCAN WIDTH      : %0d", WIDTH);
        $display("TOTAL FAULTS    : %0d", TOTAL_FAULTS);
        $display("TESTED          : %0d", tested);
        $display("SA0 DETECTED    : %0d", detected_sa0);
        $display("SA1 DETECTED    : %0d", detected_sa1);
        $display("DETECTED        : %0d", detected);
        $display("UNDETECTED      : %0d", undetected);

        $display(
            "FAULT COVERAGE  : %0.2f%%",
            fault_coverage
        );

        $display("--------------------------------");

        $fclose(report_file);

        if ((detected == TOTAL_FAULTS) &&
            (tested == TOTAL_FAULTS))
            $display("ALL TEST PATTERNS VALIDATED");
        else
            $fatal(1, "PATTERN VALIDATION FAILED");

        $finish;

    end

endmodule