//==============================================================================
// dsd_channel.v
// Single-channel DSD -> PCM path: bit map + CIC decimator
//==============================================================================
`timescale 1ns / 1ps

module dsd_channel #(
    parameter integer CIC_STAGES = 4,
    parameter integer DECIMATION = 64,
    parameter integer DIFF_DELAY = 1,
    parameter integer PCM_WIDTH  = 24
) (
    input  wire                        clk,      // DSD bit clock
    input  wire                        rst_n,
    input  wire                        enable,   // 1 = accept this bit
    input  wire                        dsd_bit,
    output wire                        pcm_valid,
    output wire signed [PCM_WIDTH-1:0] pcm_data
);

    wire signed [1:0] mapped;
    wire              mapped_valid;

    dsd_bit_mapper u_map (
        .clk          (clk),
        .rst_n        (rst_n),
        .enable       (enable),
        .dsd_bit      (dsd_bit),
        .sample       (mapped),
        .sample_valid (mapped_valid)
    );

    cic_decimator #(
        .STAGES    (CIC_STAGES),
        .R         (DECIMATION),
        .M         (DIFF_DELAY),
        .IN_WIDTH  (2),
        .OUT_WIDTH (PCM_WIDTH)
    ) u_cic (
        .clk      (clk),
        .rst_n    (rst_n),
        .in_valid (mapped_valid),
        .in_data  (mapped),
        .out_valid(pcm_valid),
        .out_data (pcm_data)
    );

endmodule
