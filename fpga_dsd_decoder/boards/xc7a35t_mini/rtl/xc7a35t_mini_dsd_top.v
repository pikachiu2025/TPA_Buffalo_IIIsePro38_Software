//==============================================================================
// xc7a35t_mini_dsd_top.v
// Board top for XC7A35T_MINI V1.0 (Artix-7 XC7A35T-2FGG484)
//
// Modes (KEY3):
//   released (1) = external native DSD on J29
 //   pressed  (0) = on-board demo SDM tone (no external audio needed)
//
 // KEY2 = active-low reset (pressed = reset)
 // LEDs = heartbeat + PCM activity / magnitude bar
//==============================================================================
`timescale 1ns / 1ps

module xc7a35t_mini_dsd_top #(
    parameter integer CIC_STAGES = 4,
    parameter integer DECIMATION = 64,
    parameter integer PCM_WIDTH  = 24,
    parameter integer DEMO_DIV   = 18
) (
    input  wire clk_50m,
    input  wire key2_n,          // KEY2 (Y1), pull-up, pressed=0
    input  wire key3_n,          // KEY3 (AA1), pressed=0 -> demo mode

    // Native DSD from J29
    input  wire dsd_clk_i,       // GPIO1_0P  F14  J29-2
    input  wire dsd_l_i,         // GPIO1_2P  D14  J29-6
    input  wire dsd_r_i,         // GPIO1_12P B17  J29-7

    // I2S master out on J29 (connect external DAC)
    output wire i2s_sck_o,       // GPIO1_1P  E14  J29-4
    output wire i2s_ws_o,        // GPIO1_3P  E16  J29-13 area / see XDC
    output wire i2s_sd_o,        // GPIO1_4P  D17

    output wire [5:0] led        // {D7..D2} active-high via board inverters? see note
);

    // Board LEDs are wired cathode-to-FPGA through resistor to VCC in schematic
    // (LED on when FPGA drives 0). Invert here so logic 1 = lit.
    wire [5:0] led_on;

    // -------------------------------------------------------------------------
    // Reset: power-on + KEY2
    // -------------------------------------------------------------------------
    reg [15:0] por_cnt = 16'd0;
    reg        por_n   = 1'b0;
    always @(posedge clk_50m) begin
        if (!por_n) begin
            por_cnt <= por_cnt + 1'b1;
            if (&por_cnt)
                por_n <= 1'b1;
        end
    end

    wire key2_sync, key3_sync;
    sync_ff #(.WIDTH(1), .STAGES(3)) u_s2 (.clk(clk_50m), .d(key2_n), .q(key2_sync));
    sync_ff #(.WIDTH(1), .STAGES(3)) u_s3 (.clk(clk_50m), .d(key3_n), .q(key3_sync));

    wire rst_n = por_n & key2_sync;
    wire demo_mode = ~key3_sync; // pressed -> demo

    // -------------------------------------------------------------------------
    // Demo SDM (sysclk domain) + clock mux into decoder bit-clock domain
    // -------------------------------------------------------------------------
    wire demo_bit_clk, demo_l, demo_r;
    demo_sdm #(
        .SYS_HZ  (50_000_000),
        .BIT_DIV (DEMO_DIV),
        .TONE_HZ (1000)
    ) u_demo (
        .clk     (clk_50m),
        .rst_n   (rst_n),
        .enable  (demo_mode),
        .bit_clk (demo_bit_clk),
        .dsd_l   (demo_l),
        .dsd_r   (demo_r)
    );

    // Clock mux: external DSD bit clock vs on-board demo bit clock.
    wire dsd_clk;
`ifdef SIMULATION
    assign dsd_clk = demo_mode ? demo_bit_clk : dsd_clk_i;
`else
    BUFGMUX #(
        .CLK_SEL_TYPE("ASYNC")
    ) u_dsd_ckmux (
        .O  (dsd_clk),
        .I0 (dsd_clk_i),
        .I1 (demo_bit_clk),
        .S  (demo_mode)
    );
`endif

    wire dsd_l = demo_mode ? demo_l : dsd_l_i;
    wire dsd_r = demo_mode ? demo_r : dsd_r_i;

    // Synchronize rst into dsd_clk domain
    wire dsd_rst_n;
    sync_ff #(.WIDTH(1), .STAGES(3)) u_srst (
        .clk (dsd_clk),
        .d   (rst_n),
        .q   (dsd_rst_n)
    );

    wire                      pcm_valid;
    wire signed [PCM_WIDTH-1:0] pcm_l, pcm_r;
    wire                      i2s_sck, i2s_ws, i2s_sd;

    dsd_decoder #(
        .CIC_STAGES (CIC_STAGES),
        .DECIMATION (DECIMATION),
        .PCM_WIDTH  (PCM_WIDTH),
        .ENABLE_I2S (1)
    ) u_dec (
        .dsd_clk    (dsd_clk),
        .rst_n      (dsd_rst_n),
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

    assign i2s_sck_o = i2s_sck;
    assign i2s_ws_o  = i2s_ws;
    assign i2s_sd_o  = i2s_sd;

    // -------------------------------------------------------------------------
    // Bring PCM activity into 50 MHz domain for LED meter
    // -------------------------------------------------------------------------
    reg                      pcm_toggle;
    reg signed [PCM_WIDTH-1:0] pcm_l_hold;
    always @(posedge dsd_clk or negedge dsd_rst_n) begin
        if (!dsd_rst_n) begin
            pcm_toggle <= 1'b0;
            pcm_l_hold <= {PCM_WIDTH{1'b0}};
        end else if (pcm_valid) begin
            pcm_toggle <= ~pcm_toggle;
            pcm_l_hold <= pcm_l;
        end
    end

    wire pcm_toggle_sys;
    sync_ff #(.WIDTH(1), .STAGES(3)) u_stog (
        .clk (clk_50m), .d(pcm_toggle), .q(pcm_toggle_sys)
    );

    reg pcm_toggle_sys_d;
    reg pcm_beat;
    always @(posedge clk_50m or negedge rst_n) begin
        if (!rst_n) begin
            pcm_toggle_sys_d <= 1'b0;
            pcm_beat         <= 1'b0;
        end else begin
            pcm_toggle_sys_d <= pcm_toggle_sys;
            pcm_beat         <= pcm_toggle_sys ^ pcm_toggle_sys_d;
        end
    end

    // Capture magnitude (abs of top bits) on beat — gray-coded transfer is
    // approximate; good enough for a LED bar.
    reg [3:0] level;
    wire [PCM_WIDTH-1:0] abs_pcm = pcm_l_hold[PCM_WIDTH-1] ? -pcm_l_hold : pcm_l_hold;
    always @(posedge clk_50m or negedge rst_n) begin
        if (!rst_n)
            level <= 4'd0;
        else if (pcm_beat)
            level <= abs_pcm[PCM_WIDTH-2 -: 4];
    end

    // Heartbeat ~1.5 Hz on 50 MHz
    reg [24:0] hb_cnt;
    always @(posedge clk_50m or negedge rst_n) begin
        if (!rst_n) hb_cnt <= 25'd0;
        else        hb_cnt <= hb_cnt + 1'b1;
    end

    // led_on[0] = heartbeat
    // led_on[1] = demo_mode
    // led_on[2] = pcm activity (sticky flash)
    // led_on[5:3] = level thermometer
    reg act_stretch;
    reg [22:0] act_cnt;
    always @(posedge clk_50m or negedge rst_n) begin
        if (!rst_n) begin
            act_stretch <= 1'b0;
            act_cnt     <= 23'd0;
        end else if (pcm_beat) begin
            act_stretch <= 1'b1;
            act_cnt     <= 23'd0;
        end else if (act_stretch) begin
            act_cnt <= act_cnt + 1'b1;
            if (&act_cnt)
                act_stretch <= 1'b0;
        end
    end

    assign led_on[0] = hb_cnt[24];
    assign led_on[1] = demo_mode;
    assign led_on[2] = act_stretch;
    assign led_on[3] = (level > 4'd3);
    assign led_on[4] = (level > 4'd7);
    assign led_on[5] = (level > 4'd11);

    // Schematic: LED anode <- 3V3 via R, cathode -> FPGA. Drive 0 to light.
    assign led = ~led_on;

endmodule

//==============================================================================
// Simple multi-stage synchronizer
//==============================================================================
module sync_ff #(
    parameter integer WIDTH  = 1,
    parameter integer STAGES = 2
) (
    input  wire             clk,
    input  wire [WIDTH-1:0] d,
    output wire [WIDTH-1:0] q
);
    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] s [0:STAGES-1];
    integer i;
    initial begin
        for (i = 0; i < STAGES; i = i + 1)
            s[i] = {WIDTH{1'b0}};
    end
    always @(posedge clk) begin
        s[0] <= d;
        for (i = 1; i < STAGES; i = i + 1)
            s[i] <= s[i-1];
    end
    assign q = s[STAGES-1];
endmodule
