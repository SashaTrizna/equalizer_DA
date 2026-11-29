`timescale 1ns / 1ps

module equ (
    input  logic clk,
    input  logic reset,
    input  logic [15:0] data_in,

    input  logic [15:0] lut_low  [0:15],
    input  logic [15:0] lut_high [0:15],

    input  logic signed [15:0] gain_low,
    input  logic signed [15:0] gain_high,

    output logic signed [15:0] sample_out,
    output logic sample_valid
);

    logic signed [34:0] low_result;
    logic signed [34:0] high_result;

    logic low_valid;
    logic high_valid;

    logic signed [50:0] low_scaled;
    logic signed [50:0] high_scaled;

    logic signed [51:0] sum_scaled;
    logic signed [51:0] result_q15;

    DA_FIR u_da_low (
        .clk           (clk),
        .reset         (reset),
        .data_in       (data_in),
        .lut           (lut_low),
        .sample_result (low_result),
        .sample_valid  (low_valid)
    );

    DA_FIR u_da_high (
        .clk           (clk),
        .reset         (reset),
        .data_in       (data_in),
        .lut           (lut_high),
        .sample_result (high_result),
        .sample_valid  (high_valid)
    );

    always_comb begin
        low_scaled  = low_result  * gain_low;
        high_scaled = high_result * gain_high;

        sum_scaled =
            {low_scaled[50], low_scaled} +
            {high_scaled[50], high_scaled};

        result_q15 = sum_scaled >>> 30;
    end

    always_comb begin
        if (result_q15 > 52'sd32767)
            sample_out = 16'sh7FFF;
        else if (result_q15 < -52'sd32768)
            sample_out = 16'sh8000;
        else
            sample_out = result_q15[15:0];
    end

    assign sample_valid = low_valid && high_valid;

endmodule
