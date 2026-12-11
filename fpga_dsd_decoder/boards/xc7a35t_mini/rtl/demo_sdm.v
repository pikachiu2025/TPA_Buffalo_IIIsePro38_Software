//==============================================================================
// demo_sdm.v
// Board self-test: triangle-wave -> 1st-order delta-sigma -> DSD-like bits
// bit_clk ≈ SYS_HZ / BIT_DIV  (50 MHz / 18 ≈ 2.778 MHz)
//==============================================================================
`timescale 1ns / 1ps

module demo_sdm #(
    parameter integer SYS_HZ  = 50_000_000,
    parameter integer BIT_DIV = 18,
    parameter integer TONE_HZ = 1000,
    parameter integer PHASE_W = 32
) (
    input  wire clk,
    input  wire rst_n,
    input  wire enable,
    output reg  bit_clk,
    output reg  dsd_l,
    output reg  dsd_r
);

    localparam integer HALF = BIT_DIV / 2;
    localparam integer DIV_W = (HALF <= 1) ? 1 : $clog2(HALF);
    localparam real BIT_HZ_R = SYS_HZ * 1.0 / BIT_DIV;
    localparam integer PHASE_INC =
        $rtoi((TONE_HZ * 1.0 / BIT_HZ_R) * (2.0 ** PHASE_W));

    reg [DIV_W-1:0]   div_cnt;
    reg [PHASE_W-1:0] phase;

    // Folded sawtooth ≈ triangle, amplitude ~0.5 FS in Q1.15
    wire signed [15:0] tone =
        phase[PHASE_W-1] ? -$signed({1'b0, phase[PHASE_W-2 -: 15]})
                         :  $signed({1'b0, phase[PHASE_W-2 -: 15]});

    reg  signed [23:0] integ;
    wire signed [23:0] tone_ext = {{8{tone[15]}}, tone};
    wire signed [23:0] fb       = dsd_l ? 24'sd8192 : -24'sd8192;
    wire signed [23:0] integ_n  = integ + tone_ext - fb;
    wire               bit_n    = ~integ_n[23];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            div_cnt <= {DIV_W{1'b0}};
            bit_clk <= 1'b0;
            phase   <= {PHASE_W{1'b0}};
            integ   <= 24'sd0;
            dsd_l   <= 1'b0;
            dsd_r   <= 1'b0;
        end else if (!enable) begin
            div_cnt <= {DIV_W{1'b0}};
            bit_clk <= 1'b0;
        end else if (div_cnt == HALF - 1) begin
            div_cnt <= {DIV_W{1'b0}};
            bit_clk <= ~bit_clk;
            if (!bit_clk) begin
                phase <= phase + PHASE_INC;
                integ <= integ_n;
                dsd_l <= bit_n;
                dsd_r <= bit_n;
            end
        end else begin
            div_cnt <= div_cnt + 1'b1;
        end
    end

endmodule
