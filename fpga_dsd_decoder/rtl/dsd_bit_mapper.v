//==============================================================================
// dsd_bit_mapper.v
// Map DSD 1-bit stream to bipolar signed sample: 1 -> +1, 0 -> -1
//==============================================================================
`timescale 1ns / 1ps

module dsd_bit_mapper (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       enable,   // sample enable (usually 1 every DSD bit clock)
    input  wire       dsd_bit,
    output reg signed [1:0] sample, // +1 or -1
    output reg        sample_valid
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sample       <= 2'sd0;
            sample_valid <= 1'b0;
        end else begin
            sample_valid <= enable;
            if (enable) begin
                // DSD convention: '1' = +full scale, '0' = -full scale
                sample <= dsd_bit ? 2'sd1 : -2'sd1;
            end
        end
    end

endmodule
