`timescale 1ns/1ps

module aes_128_accelerator_dft (
    input  logic         clk,
    input  logic         rst,
    input  logic         start,
    input  logic [127:0] plaintext,
    input  logic [127:0] cipher_key,

    input  logic         scan_en,
    input  logic         scan_in,
    output wire          scan_out,

    output wire [127:0]  ciphertext,
    output wire          busy,
    output wire          done
);

    localparam WIDTH = 388;

    localparam [1:0] IDLE    = 2'b00;
    localparam [1:0] COMPUTE = 2'b01;
    localparam [1:0] FINISH  = 2'b10;

    wire [WIDTH-1:0] scan_q;
    logic [WIDTH-1:0] scan_d;

    wire [127:0] core_plaintext;
    wire [127:0] core_key;
    wire [127:0] core_ciphertext;
    wire [1:0] state;

    // Scan register mapping
    assign core_plaintext = scan_q[127:0];
    assign core_key       = scan_q[255:128];
    assign ciphertext     = scan_q[383:256];
    assign state          = scan_q[385:384];
    assign busy           = scan_q[386];
    assign done           = scan_q[387];

    // Existing AES core
    aes_128_core u_core (
        .plaintext  (core_plaintext),
        .cipher_key (core_key),
        .ciphertext (core_ciphertext)
    );

    // Scan chain
    scan_chain #(
        .WIDTH(WIDTH)
    ) u_scan_chain (
        .clk      (clk),
        .rst      (rst),
        .scan_en  (scan_en),
        .scan_in  (scan_in),
        .d        (scan_d),
        .q        (scan_q),
        .scan_out (scan_out)
    );

    // Functional next-state logic
    always_comb begin

        scan_d = scan_q;

        // Done is a one-cycle pulse
        scan_d[387] = 1'b0;

        case (state)

            IDLE: begin

                scan_d[386] = 1'b0;

                if (start) begin

                    scan_d[127:0]   = plaintext;
                    scan_d[255:128] = cipher_key;
                    scan_d[386]     = 1'b1;
                    scan_d[385:384] = COMPUTE;

                end

            end

            COMPUTE: begin

                scan_d[386]     = 1'b1;
                scan_d[385:384] = FINISH;

            end

            FINISH: begin

                scan_d[383:256] = core_ciphertext;
                scan_d[386]     = 1'b0;
                scan_d[387]     = 1'b1;
                scan_d[385:384] = IDLE;

            end

            default: begin

                scan_d[385:384] = IDLE;
                scan_d[386]     = 1'b0;

            end

        endcase

    end

endmodule