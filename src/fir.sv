`timescale 1ns / 1ps

module fir (
    input  logic         clk,
    input  logic         reset,
    input  logic         rw,
    input  logic  [15:0] data_in,
    output logic  [15:0] taps [0:4]
);

    parameter REGS = 5;
    logic [15:0] chain_data [0:REGS-1];

    genvar i;
    generate
        for (i = 0; i < REGS; i = i + 1) begin : reg_chain
            register u_reg (
                .clk        (clk),
                .rst        (reset),
                .rw         (rw),
                .write_data (i == 0 ? data_in : chain_data[i-1]),
                .read_data  (chain_data[i])
            );
        end
    endgenerate

    assign taps = chain_data;

endmodule
