//==============================================================================
// cic_decimator.v
// Parameterized Hogenauer CIC decimator for DSD -> multi-bit PCM
//
// Integrators @ bit rate -> downsample by R -> combs @ PCM rate
// Default for DSD64 -> 44.1 kHz: STAGES=4, R=64, M=1
//==============================================================================
`timescale 1ns / 1ps

module cic_decimator #(
    parameter integer STAGES    = 4,
    parameter integer R         = 64,
    parameter integer M         = 1,
    parameter integer IN_WIDTH  = 2,
    parameter integer OUT_WIDTH = 24
) (
    input  wire                         clk,
    input  wire                         rst_n,
    input  wire                         in_valid,
    input  wire signed [IN_WIDTH-1:0]   in_data,
    output reg                          out_valid,
    output reg  signed [OUT_WIDTH-1:0]  out_data
);

    function integer clog2;
        input integer value;
        integer i;
        begin
            clog2 = 0;
            for (i = value - 1; i > 0; i = i >> 1)
                clog2 = clog2 + 1;
        end
    endfunction

    localparam integer GROWTH    = STAGES * clog2(R * M);
    localparam integer ACC_WIDTH = IN_WIDTH + GROWTH + 2;
    // Map CIC DC gain (R*M)^STAGES onto nearly full-scale signed OUT_WIDTH:
    //   comb ≈ ±(R*M)^N  for ±1 FS input  →  shift so peak ≈ 2^(OUT_WIDTH-1)
    localparam integer GAIN_SHIFT = (GROWTH > (OUT_WIDTH - 1))
                                  ? (GROWTH - (OUT_WIDTH - 1))
                                  : 0;
    localparam integer GAIN_LEFT  = (GROWTH >= (OUT_WIDTH - 1))
                                  ? 0
                                  : ((OUT_WIDTH - 1) - GROWTH);
    localparam integer DEC_W = (R <= 2) ? 1 : clog2(R);

    // -------------------------------------------------------------------------
    // Integrators with combinatorial next-state (so decimation samples
    // include the current input beat)
    // -------------------------------------------------------------------------
    reg  signed [ACC_WIDTH-1:0] integ [0:STAGES-1];
    wire signed [ACC_WIDTH-1:0] integ_next [0:STAGES-1];
    integer si;

    assign integ_next[0] = integ[0] + {{(ACC_WIDTH-IN_WIDTH){in_data[IN_WIDTH-1]}}, in_data};
    genvar gi;
    generate
        for (gi = 1; gi < STAGES; gi = gi + 1) begin : g_integ_next
            assign integ_next[gi] = integ[gi] + integ_next[gi-1];
        end
    endgenerate

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (si = 0; si < STAGES; si = si + 1)
                integ[si] <= {ACC_WIDTH{1'b0}};
        end else if (in_valid) begin
            for (si = 0; si < STAGES; si = si + 1)
                integ[si] <= integ_next[si];
        end
    end

    // -------------------------------------------------------------------------
    // Decimation strobe after every R input samples
    // -------------------------------------------------------------------------
    reg [DEC_W-1:0]            dec_cnt;
    reg                        comb_strobe;
    reg signed [ACC_WIDTH-1:0] integ_sample;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dec_cnt      <= {DEC_W{1'b0}};
            comb_strobe  <= 1'b0;
            integ_sample <= {ACC_WIDTH{1'b0}};
        end else begin
            comb_strobe <= 1'b0;
            if (in_valid) begin
                if (dec_cnt == R - 1) begin
                    dec_cnt      <= {DEC_W{1'b0}};
                    comb_strobe  <= 1'b1;
                    integ_sample <= integ_next[STAGES-1];
                end else begin
                    dec_cnt <= dec_cnt + 1'b1;
                end
            end
        end
    end

    // -------------------------------------------------------------------------
    // Comb section
    // -------------------------------------------------------------------------
    reg signed [ACC_WIDTH-1:0] comb_z [0:STAGES-1][0:M-1];
    reg signed [ACC_WIDTH-1:0] comb_x [0:STAGES];
    integer sc, sm;

    always @(*) begin
        comb_x[0] = integ_sample;
        for (sc = 0; sc < STAGES; sc = sc + 1)
            comb_x[sc+1] = comb_x[sc] - comb_z[sc][M-1];
    end

    wire signed [ACC_WIDTH-1:0] comb_result = comb_x[STAGES];
    wire signed [ACC_WIDTH-1:0] scaled =
        (GAIN_LEFT > 0)  ? (comb_result <<< GAIN_LEFT) :
        (GAIN_SHIFT > 0) ? (comb_result >>> GAIN_SHIFT) :
                           comb_result;

    wire signed [OUT_WIDTH-1:0] sat_max = {1'b0, {(OUT_WIDTH-1){1'b1}}};
    wire signed [OUT_WIDTH-1:0] sat_min = {1'b1, {(OUT_WIDTH-1){1'b0}}};
    wire signed [ACC_WIDTH-1:0] sat_max_ext =
        {{(ACC_WIDTH-OUT_WIDTH){1'b0}}, sat_max};
    wire signed [ACC_WIDTH-1:0] sat_min_ext =
        {{(ACC_WIDTH-OUT_WIDTH){1'b1}}, sat_min};

    reg signed [OUT_WIDTH-1:0] sat_out;
    always @(*) begin
        if (scaled > sat_max_ext)
            sat_out = sat_max;
        else if (scaled < sat_min_ext)
            sat_out = sat_min;
        else
            sat_out = scaled[OUT_WIDTH-1:0];
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (sc = 0; sc < STAGES; sc = sc + 1)
                for (sm = 0; sm < M; sm = sm + 1)
                    comb_z[sc][sm] <= {ACC_WIDTH{1'b0}};
            out_valid <= 1'b0;
            out_data  <= {OUT_WIDTH{1'b0}};
        end else begin
            out_valid <= 1'b0;
            if (comb_strobe) begin
                for (sc = 0; sc < STAGES; sc = sc + 1) begin
                    if (M == 1) begin
                        comb_z[sc][0] <= comb_x[sc];
                    end else begin
                        for (sm = M - 1; sm > 0; sm = sm - 1)
                            comb_z[sc][sm] <= comb_z[sc][sm-1];
                        comb_z[sc][0] <= comb_x[sc];
                    end
                end
                out_valid <= 1'b1;
                out_data  <= sat_out;
            end
        end
    end

endmodule
