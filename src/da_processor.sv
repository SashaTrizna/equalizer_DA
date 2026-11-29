`timescale 1ns / 1ps

module da_processor (
    input  logic         clk,
    input  logic         en,

    input  logic [3:0]   addr [0:7],
    input  logic [7:0]   sign_ctrl,

    input  logic [15:0]  lut [0:15],

    output logic signed [34:0] da_result
);

    logic signed [15:0] rom_dout [0:7];
    logic signed [15:0] rom_term [0:7];

    logic [7:0] sign_pipe;

    logic signed [34:0] rom_ext [0:7];
    logic signed [34:0] weighted_sum;

    genvar i;

    generate
        for (i = 0; i < 8; i = i + 1) begin : rom_bank_inst

            rams_sp_rom_1 u_rom (
                .clk  (clk),
                .en   (en),
                .addr (addr[i]),
                .lut  (lut),
                .dout (rom_dout[i])
            );

        end
    endgenerate

    always_ff @(posedge clk) begin
        if (en) begin
            sign_pipe <= sign_ctrl;
        end
    end

    always_comb begin
        for (int k = 0; k < 8; k++) begin

            if (sign_pipe[k])
                rom_term[k] = -rom_dout[k];
            else
                rom_term[k] = rom_dout[k];

            rom_ext[k] = rom_term[k];

        end
    end

    always_comb begin
        weighted_sum = '0;

        for (int k = 0; k < 8; k++) begin
            weighted_sum += (rom_ext[k] <<< k);
        end
    end

    assign da_result = weighted_sum;

endmodule