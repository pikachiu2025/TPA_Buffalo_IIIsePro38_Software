//==============================================================================
// dop_unpack.v
// DSD over PCM (DoP) unpacker
 //
 // DoP packs 16 DSD bits into the low 16 bits of a 24-bit PCM word, with a
 // marker in the top 8 bits that alternates 0x05 / 0xFA between samples.
 // This module detects the marker pair and emits a 16-bit parallel DSD chunk
 // plus a bit-serial stream at 16x the PCM sample rate (burst).
 //==============================================================================
`timescale 1ns / 1ps

module dop_unpack #(
    parameter integer PCM_WIDTH = 24
) (
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire                        pcm_valid,
    input  wire signed [PCM_WIDTH-1:0] pcm_l,
    input  wire signed [PCM_WIDTH-1:0] pcm_r,

    output reg                         dop_locked,
    output reg                         dsd_bit_valid,
    output reg                         dsd_l,
    output reg                         dsd_r,
    output reg                         marker_error
);

    localparam [7:0] MARK_A = 8'h05;
    localparam [7:0] MARK_B = 8'hFA;

    reg        expect_b;
    reg [3:0]  bit_idx;
    reg        shifting;
    reg [15:0] shift_l, shift_r;

    wire [7:0]  mark_l = pcm_l[23:16];
    wire [7:0]  mark_r = pcm_r[23:16];
    wire [15:0] data_l = pcm_l[15:0];
    wire [15:0] data_r = pcm_r[15:0];

    wire marks_ok = (mark_l == mark_r) &&
                    ((expect_b && (mark_l == MARK_B)) ||
                     (!expect_b && (mark_l == MARK_A)));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dop_locked    <= 1'b0;
            dsd_bit_valid <= 1'b0;
            dsd_l         <= 1'b0;
            dsd_r         <= 1'b0;
            marker_error  <= 1'b0;
            expect_b      <= 1'b0;
            bit_idx       <= 4'd0;
            shifting      <= 1'b0;
            shift_l       <= 16'd0;
            shift_r       <= 16'd0;
        end else begin
            dsd_bit_valid <= 1'b0;
            marker_error  <= 1'b0;

            if (shifting) begin
                // MSB-first within the 16-bit DoP payload
                dsd_l         <= shift_l[15];
                dsd_r         <= shift_r[15];
                dsd_bit_valid <= 1'b1;
                shift_l       <= {shift_l[14:0], 1'b0};
                shift_r       <= {shift_r[14:0], 1'b0};
                if (bit_idx == 4'd15) begin
                    shifting <= 1'b0;
                    bit_idx  <= 4'd0;
                end else begin
                    bit_idx <= bit_idx + 1'b1;
                end
            end else if (pcm_valid) begin
                if (marks_ok) begin
                    dop_locked <= 1'b1;
                    expect_b   <= ~expect_b;
                    shift_l    <= data_l;
                    shift_r    <= data_r;
                    shifting   <= 1'b1;
                    bit_idx    <= 4'd0;
                end else begin
                    // Try to resync: accept either marker as new A/B phase
                    if (mark_l == MARK_A && mark_r == MARK_A) begin
                        expect_b   <= 1'b1;
                        dop_locked <= 1'b0;
                    end else if (mark_l == MARK_B && mark_r == MARK_B) begin
                        expect_b   <= 1'b0;
                        dop_locked <= 1'b0;
                    end else begin
                        marker_error <= 1'b1;
                        dop_locked   <= 1'b0;
                    end
                end
            end
        end
    end

endmodule
