//==============================================================================
// dsd_decoder_top.v
// Integration wrapper: native DSD or DoP input -> stereo PCM / I2S
//==============================================================================
`timescale 1ns / 1ps

module dsd_decoder_top #(
    parameter integer CIC_STAGES = 4,
    parameter integer DECIMATION = 64,
    parameter integer PCM_WIDTH  = 24,
    // 0 = native DSD on dsd_l/dsd_r @ dsd_clk
    // 1 = DoP on dop_pcm_* @ dsd_clk (bit clock must be fast enough to
    //     serialize 16 DoP bits between PCM samples)
    parameter integer INPUT_MODE = 0
) (
    input  wire                        dsd_clk,
    input  wire                        rst_n,

    // Native DSD
    input  wire                        dsd_l,
    input  wire                        dsd_r,

    // DoP input (ignored when INPUT_MODE=0)
    input  wire                        dop_pcm_valid,
    input  wire signed [23:0]          dop_pcm_l,
    input  wire signed [23:0]          dop_pcm_r,

    output wire                        dop_locked,
    output wire                        marker_error,

    output wire                        pcm_valid,
    output wire signed [PCM_WIDTH-1:0] pcm_l,
    output wire signed [PCM_WIDTH-1:0] pcm_r,

    output wire                        i2s_sck,
    output wire                        i2s_ws,
    output wire                        i2s_sd
);

    wire bit_l, bit_r, bit_valid;
    wire dop_locked_i, marker_error_i;

    generate
        if (INPUT_MODE == 0) begin : g_native
            assign bit_l          = dsd_l;
            assign bit_r          = dsd_r;
            assign bit_valid      = 1'b1;
            assign dop_locked_i   = 1'b1;
            assign marker_error_i = 1'b0;
        end else begin : g_dop
            dop_unpack u_dop (
                .clk           (dsd_clk),
                .rst_n         (rst_n),
                .pcm_valid     (dop_pcm_valid),
                .pcm_l         (dop_pcm_l),
                .pcm_r         (dop_pcm_r),
                .dop_locked    (dop_locked_i),
                .dsd_bit_valid (bit_valid),
                .dsd_l         (bit_l),
                .dsd_r         (bit_r),
                .marker_error  (marker_error_i)
            );
        end
    endgenerate

    assign dop_locked   = dop_locked_i;
    assign marker_error = marker_error_i;

    dsd_decoder #(
        .CIC_STAGES (CIC_STAGES),
        .DECIMATION (DECIMATION),
        .PCM_WIDTH  (PCM_WIDTH),
        .ENABLE_I2S (1)
    ) u_dec (
        .dsd_clk    (dsd_clk),
        .rst_n      (rst_n),
        .dsd_enable (bit_valid & dop_locked_i),
        .dsd_l      (bit_l),
        .dsd_r      (bit_r),
        .pcm_valid  (pcm_valid),
        .pcm_l      (pcm_l),
        .pcm_r      (pcm_r),
        .i2s_sck    (i2s_sck),
        .i2s_ws     (i2s_ws),
        .i2s_sd     (i2s_sd)
    );

endmodule
