//==============================================================================
// dsd_decoder.v
// Stereo FPGA DSD decoder
//
 // Inputs : DSD bit clock + left/right 1-bit data (native DSD / raw DSD)
 // Outputs: parallel PCM L/R + optional I2S master (SCK/WS/SD)
 //
 // Typical rates:
 //   DSD64  (2.8224 MHz) + DECIMATION=64 -> 44.1 kHz / 24-bit PCM
 //   DSD64  + DECIMATION=32              -> 88.2 kHz
 //   DSD128 (5.6448 MHz) + DECIMATION=64 -> 88.2 kHz
 //==============================================================================
`timescale 1ns / 1ps

module dsd_decoder #(
    parameter integer CIC_STAGES   = 4,
    parameter integer DECIMATION   = 64,
    parameter integer DIFF_DELAY   = 1,
    parameter integer PCM_WIDTH    = 24,
    parameter integer I2S_N_BCLK   = 64,
    parameter integer ENABLE_I2S   = 1
) (
    input  wire                        dsd_clk,
    input  wire                        rst_n,
    input  wire                        dsd_enable, // gate / mute input stream
    input  wire                        dsd_l,
    input  wire                        dsd_r,

    // Parallel PCM
    output wire                        pcm_valid,
    output wire signed [PCM_WIDTH-1:0] pcm_l,
    output wire signed [PCM_WIDTH-1:0] pcm_r,

    // I2S master (tied off when ENABLE_I2S=0)
    output wire                        i2s_sck,
    output wire                        i2s_ws,
    output wire                        i2s_sd
);

    wire pcm_valid_l, pcm_valid_r;
    wire signed [PCM_WIDTH-1:0] pcm_l_i, pcm_r_i;

    dsd_channel #(
        .CIC_STAGES (CIC_STAGES),
        .DECIMATION (DECIMATION),
        .DIFF_DELAY (DIFF_DELAY),
        .PCM_WIDTH  (PCM_WIDTH)
    ) u_ch_l (
        .clk       (dsd_clk),
        .rst_n     (rst_n),
        .enable    (dsd_enable),
        .dsd_bit   (dsd_l),
        .pcm_valid (pcm_valid_l),
        .pcm_data  (pcm_l_i)
    );

    dsd_channel #(
        .CIC_STAGES (CIC_STAGES),
        .DECIMATION (DECIMATION),
        .DIFF_DELAY (DIFF_DELAY),
        .PCM_WIDTH  (PCM_WIDTH)
    ) u_ch_r (
        .clk       (dsd_clk),
        .rst_n     (rst_n),
        .enable    (dsd_enable),
        .dsd_bit   (dsd_r),
        .pcm_valid (pcm_valid_r),
        .pcm_data  (pcm_r_i)
    );

    // Both channels share the same clock / enable, so valids align.
    assign pcm_valid = pcm_valid_l & pcm_valid_r;
    assign pcm_l     = pcm_l_i;
    assign pcm_r     = pcm_r_i;

    generate
        if (ENABLE_I2S != 0) begin : g_i2s
            wire i2s_ready;
            i2s_transmitter #(
                .PCM_WIDTH (PCM_WIDTH),
                .N_BCLK    (I2S_N_BCLK)
            ) u_i2s (
                .clk       (dsd_clk),
                .rst_n     (rst_n),
                .pcm_valid (pcm_valid & i2s_ready),
                .pcm_l     (pcm_l_i),
                .pcm_r     (pcm_r_i),
                .sck       (i2s_sck),
                .ws        (i2s_ws),
                .sd        (i2s_sd),
                .ready     (i2s_ready)
            );
        end else begin : g_no_i2s
            assign i2s_sck = 1'b0;
            assign i2s_ws  = 1'b0;
            assign i2s_sd  = 1'b0;
        end
    endgenerate

endmodule
