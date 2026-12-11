//==============================================================================
// i2s_transmitter.v
// Philips I2S master: WS=0 left / WS=1 right, MSB first, 1-SCK delay after WS
//==============================================================================
`timescale 1ns / 1ps

module i2s_transmitter #(
    parameter integer PCM_WIDTH = 24,
    parameter integer N_BCLK    = 64
) (
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire                        pcm_valid,
    input  wire signed [PCM_WIDTH-1:0] pcm_l,
    input  wire signed [PCM_WIDTH-1:0] pcm_r,
    output wire                        sck,
    output reg                         ws,
    output reg                         sd,
    output reg                         ready
);

    localparam integer CH_BITS = N_BCLK / 2;
    localparam integer CNT_W   = (N_BCLK <= 2) ? 1 : $clog2(N_BCLK);

    assign sck = clk;

    reg signed [PCM_WIDTH-1:0] hold_l, hold_r;
    reg signed [PCM_WIDTH-1:0] shift_l, shift_r;
    reg [CNT_W-1:0]            bit_cnt;
    reg                        have_sample;

    integer bit_pos;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hold_l      <= {PCM_WIDTH{1'b0}};
            hold_r      <= {PCM_WIDTH{1'b0}};
            shift_l     <= {PCM_WIDTH{1'b0}};
            shift_r     <= {PCM_WIDTH{1'b0}};
            bit_cnt     <= {CNT_W{1'b0}};
            ws          <= 1'b0;
            sd          <= 1'b0;
            have_sample <= 1'b0;
            ready       <= 1'b1;
        end else begin
            if (pcm_valid && ready) begin
                hold_l      <= pcm_l;
                hold_r      <= pcm_r;
                have_sample <= 1'b1;
                ready       <= 1'b0;
            end

            if (bit_cnt == N_BCLK - 1) begin
                bit_cnt <= {CNT_W{1'b0}};
                ws      <= 1'b0;
                if (have_sample) begin
                    shift_l     <= hold_l;
                    shift_r     <= hold_r;
                    have_sample <= 1'b0;
                    ready       <= 1'b1;
                end else begin
                    shift_l <= {PCM_WIDTH{1'b0}};
                    shift_r <= {PCM_WIDTH{1'b0}};
                    ready   <= 1'b1;
                end
            end else begin
                bit_cnt <= bit_cnt + 1'b1;
                if (bit_cnt == CH_BITS - 1)
                    ws <= 1'b1;
            end

            if (bit_cnt < CH_BITS) begin
                bit_pos = bit_cnt - 1;
                if (bit_cnt >= 1 && bit_pos < PCM_WIDTH)
                    sd <= shift_l[PCM_WIDTH - 1 - bit_pos];
                else
                    sd <= 1'b0;
            end else begin
                bit_pos = bit_cnt - CH_BITS - 1;
                if ((bit_cnt - CH_BITS) >= 1 && bit_pos < PCM_WIDTH)
                    sd <= shift_r[PCM_WIDTH - 1 - bit_pos];
                else
                    sd <= 1'b0;
            end
        end
    end

endmodule
