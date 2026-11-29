`timescale 1ns / 1ps

module DA_FIR (
    input  logic clk,
    input  logic reset,
    input  logic [15:0] data_in,
    input  logic [15:0] lut [0:15],

    output logic signed [34:0] sample_result,
    output logic sample_valid
);

    logic [15:0] taps [0:4];

    logic fir_we;
    logic da_en;
    logic addr_group;

    logic [3:0] addr [0:7];
    logic [7:0] sign_ctrl;

    logic signed [34:0] da_result;

    fir u_fir (
        .clk     (clk),
        .reset   (reset),
        .rw      (fir_we),
        .data_in (data_in),
        .taps    (taps)
    );

    StateMachine u_state_machine (
    .clk           (clk),
    .reset         (reset),
    .da_result     (da_result),
    .lut_first     ($signed(lut[0])),
    .fir_we        (fir_we),
    .da_en         (da_en),
    .addr_group    (addr_group),
    .sample_result (sample_result),
    .sample_valid  (sample_valid)
);

    always_comb begin
        for (int k = 0; k < 8; k++) begin

            if (addr_group) begin

                addr[k] = {
                    taps[4][k+8] ^ taps[0][k+8],
                    taps[3][k+8] ^ taps[0][k+8],
                    taps[2][k+8] ^ taps[0][k+8],
                    taps[1][k+8] ^ taps[0][k+8]
                };

                sign_ctrl[k] = taps[0][k+8] ^ (k == 7);

            end else begin

                addr[k] = {
                    taps[4][k] ^ taps[0][k],
                    taps[3][k] ^ taps[0][k],
                    taps[2][k] ^ taps[0][k],
                    taps[1][k] ^ taps[0][k]
                };

                sign_ctrl[k] = taps[0][k];

            end
        end
    end

    da_processor u_da_processor (
        .clk       (clk),
        .en        (da_en),
        .addr      (addr),
        .sign_ctrl (sign_ctrl),
        .lut       (lut),
        .da_result (da_result)
    );

endmodule