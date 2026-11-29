`timescale 1ns / 1ps

module rams_sp_rom_1 (
    input  logic        clk,
    input  logic        en,
    input  logic [3:0]  addr,
    input  logic [15:0] lut [0:15],
    output logic [15:0] dout
);

    (* rom_style = "block" *) logic [15:0] data;

    always_ff @(posedge clk) begin
        if (en) begin
            data <= lut[addr];
        end
    end

    assign dout = data;

endmodule