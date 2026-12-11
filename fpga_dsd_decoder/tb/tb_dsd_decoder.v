//==============================================================================
// tb_dsd_decoder.v
// Generate a sine via 1st-order delta-sigma, decode with CIC, dump PCM
//==============================================================================
`timescale 1ns / 1ps

module tb_dsd_decoder;

    localparam real    DSD_HZ      = 2_822_400.0; // DSD64
    localparam real    HALF_NS     = 1e9 / (2.0 * DSD_HZ);
    localparam integer DECIMATION  = 64;
    localparam integer PCM_WIDTH   = 24;
    localparam integer CIC_STAGES  = 4;
    localparam real    TONE_HZ     = 1000.0;
    localparam real    TONE_AMP    = 0.5;         // FS fraction
    localparam integer WARMUP_PCM  = 16;
    localparam integer CAPTURE_PCM = 128;

    reg         dsd_clk;
    reg         rst_n;
    reg         dsd_l;
    reg         dsd_r;

    wire        pcm_valid;
    wire signed [PCM_WIDTH-1:0] pcm_l, pcm_r;
    wire        i2s_sck, i2s_ws, i2s_sd;

    dsd_decoder #(
        .CIC_STAGES (CIC_STAGES),
        .DECIMATION (DECIMATION),
        .PCM_WIDTH  (PCM_WIDTH),
        .ENABLE_I2S (1)
    ) dut (
        .dsd_clk    (dsd_clk),
        .rst_n      (rst_n),
        .dsd_enable (1'b1),
        .dsd_l      (dsd_l),
        .dsd_r      (dsd_r),
        .pcm_valid  (pcm_valid),
        .pcm_l      (pcm_l),
        .pcm_r      (pcm_r),
        .i2s_sck    (i2s_sck),
        .i2s_ws     (i2s_ws),
        .i2s_sd     (i2s_sd)
    );

    // Clock
    initial dsd_clk = 1'b0;
    always #(HALF_NS) dsd_clk = ~dsd_clk;

    // First-order delta-sigma modulator (shared phase for L=R mono tone)
    real phase;
    real phase_inc;
    real x, integ, feedback;
    integer bit_count;
    integer pcm_count;
    integer pass_pcm;
    integer fail;
    integer fd;
    reg signed [PCM_WIDTH-1:0] pcm_min, pcm_max;
    reg signed [63:0] pcm_sum;
    reg signed [63:0] pcm_abs_sum;

    initial begin
        $dumpfile("tb_dsd_decoder.vcd");
        $dumpvars(0, tb_dsd_decoder);

        rst_n      = 1'b0;
        dsd_l      = 1'b0;
        dsd_r      = 1'b0;
        phase      = 0.0;
        phase_inc  = 2.0 * 3.141592653589793 * TONE_HZ / DSD_HZ;
        integ      = 0.0;
        bit_count  = 0;
        pcm_count  = 0;
        pass_pcm   = 0;
        fail       = 0;
        pcm_min    = {1'b0, {(PCM_WIDTH-1){1'b1}}};
        pcm_max    = {1'b1, {(PCM_WIDTH-1){1'b0}}};
        pcm_sum    = 0;
        pcm_abs_sum= 0;

        fd = $fopen("pcm_out.csv", "w");
        $fwrite(fd, "idx,pcm_l,pcm_r\n");

        repeat (20) @(posedge dsd_clk);
        rst_n = 1'b1;

        // Run until enough PCM frames captured
        while (pass_pcm < CAPTURE_PCM) begin
            @(posedge dsd_clk);
            // Analog sine -> 1st order SDM
            x        = TONE_AMP * $sin(phase);
            phase    = phase + phase_inc;
            integ    = integ + (x - feedback);
            if (integ >= 0.0) begin
                dsd_l    = 1'b1;
                dsd_r    = 1'b1;
                feedback = 1.0;
            end else begin
                dsd_l    = 1'b0;
                dsd_r    = 1'b0;
                feedback = -1.0;
            end
            bit_count = bit_count + 1;

            if (pcm_valid) begin
                pcm_count = pcm_count + 1;
                if (pcm_count > WARMUP_PCM) begin
                    $fwrite(fd, "%0d,%0d,%0d\n", pass_pcm, pcm_l, pcm_r);
                    if (pcm_l < pcm_min) pcm_min = pcm_l;
                    if (pcm_l > pcm_max) pcm_max = pcm_l;
                    pcm_sum     = pcm_sum + pcm_l;
                    pcm_abs_sum = pcm_abs_sum + ((pcm_l < 0) ? -pcm_l : pcm_l);
                    pass_pcm    = pass_pcm + 1;
                end
            end
        end

        $fclose(fd);

        $display("--------------------------------------------------");
        $display("DSD bits processed : %0d", bit_count);
        $display("PCM frames captured: %0d", pass_pcm);
        $display("PCM min/max        : %0d / %0d", pcm_min, pcm_max);
        $display("PCM mean           : %0d", pcm_sum / pass_pcm);
        $display("PCM mean |x|       : %0d", pcm_abs_sum / pass_pcm);
        $display("--------------------------------------------------");

        // Sanity checks: swing exists, not stuck, mean near 0 relative to swing
        if ((pcm_max - pcm_min) < (1 <<< (PCM_WIDTH-8))) begin
            $display("FAIL: PCM swing too small");
            fail = fail + 1;
        end
        if ((pcm_abs_sum / pass_pcm) < (1 <<< (PCM_WIDTH-10))) begin
            $display("FAIL: PCM energy too low");
            fail = fail + 1;
        end
        if (((pcm_sum > 0) ? pcm_sum : -pcm_sum) > (pcm_abs_sum / 2)) begin
            $display("FAIL: PCM DC offset suspiciously large");
            fail = fail + 1;
        end

        if (fail == 0)
            $display("PASS: DSD decoder produced plausible PCM from sine SDM");
        else
            $display("FAIL: %0d check(s) failed", fail);

        $finish;
    end

    // Watchdog
    initial begin
        #(200_000_000); // 200 ms sim time max
        $display("FAIL: watchdog timeout");
        $finish;
    end

endmodule
