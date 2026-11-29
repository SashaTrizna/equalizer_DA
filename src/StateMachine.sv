`timescale 1ns / 1ps

module StateMachine (
    input  logic        clk,
    input  logic        reset,
    input  logic signed [34:0] da_result,
    input  logic signed [15:0] lut_first,

    output logic        fir_we,
    output logic        da_en,
    output logic        addr_group,
    output logic signed [34:0] sample_result,
    output logic        sample_valid
);

    typedef enum logic [2:0] {
        IDLE       = 3'd0,
        LOAD       = 3'd1,
        PROCESS_HI = 3'd2,
        PROCESS_LO = 3'd3,
        OUTPUT     = 3'd4
    } state_t;

    state_t state;

    logic signed [34:0] high_sum;
    logic signed [34:0] high_extended;
    logic signed [34:0] low_extended;
    logic signed [34:0] correction;

    assign correction = lut_first;

    assign high_extended = high_sum <<< 8;
    assign low_extended  = da_result;

    always_comb begin
        sample_result =
            high_extended + low_extended + correction;
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            state    <= IDLE;
            high_sum <= 35'sd0;
        end else begin
            case (state)
                IDLE:       state <= LOAD;
                LOAD:       state <= PROCESS_HI;
                PROCESS_HI: state <= PROCESS_LO;

                PROCESS_LO: begin
                    high_sum <= da_result;
                    state    <= OUTPUT;
                end

                OUTPUT: state <= LOAD;

                default: state <= IDLE;
            endcase
        end
    end

    always_comb begin
        fir_we       = 1'b0;
        da_en        = 1'b0;
        addr_group   = 1'b0;
        sample_valid = 1'b0;

        case (state)
            LOAD: begin
                fir_we = 1'b1;
            end

            PROCESS_HI: begin
                da_en      = 1'b1;
                addr_group = 1'b1;
            end

            PROCESS_LO: begin
                da_en      = 1'b1;
                addr_group = 1'b0;
            end

            OUTPUT: begin
                sample_valid = 1'b1;
            end

            default: begin
            end
        endcase
    end

endmodule
