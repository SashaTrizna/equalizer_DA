`timescale 1ns / 1ps

module register (
    input  logic        clk,
    input  logic        rst,
    input  logic        rw,
    input  logic [15:0] write_data,
    output logic [15:0] read_data
);
    always_ff @(posedge clk) begin
        if (rst) begin
            read_data <= 16'd0;
        end else if (rw) begin
            read_data <= write_data;
        end
    end
endmodule
