//==============================================================================
// tb_xc7a35t_mini.v — board-top smoke test (demo mode on KEY3)
//==============================================================================
`timescale 1ns / 1ps
`define SIMULATION

module tb_xc7a35t_mini;

    reg clk_50m;
    reg key2_n;
    reg key3_n;
    reg dsd_clk_i, dsd_l_i, dsd_r_i;
    wire i2s_sck_o, i2s_ws_o, i2s_sd_o;
    wire [5:0] led;

    xc7a35t_mini_dsd_top #(
        .DECIMATION (64),
        .DEMO_DIV   (18)
    ) dut (
        .clk_50m   (clk_50m),
        .key2_n    (key2_n),
        .key3_n    (key3_n),
        .dsd_clk_i (dsd_clk_i),
        .dsd_l_i   (dsd_l_i),
        .dsd_r_i   (dsd_r_i),
        .i2s_sck_o (i2s_sck_o),
        .i2s_ws_o  (i2s_ws_o),
        .i2s_sd_o  (i2s_sd_o),
        .led       (led)
    );

    initial clk_50m = 1'b0;
    always #10 clk_50m = ~clk_50m; // 50 MHz

    integer cycles;
    integer saw_activity;
    integer saw_demo_led;

    initial begin
        $dumpfile("tb_xc7a35t_mini.vcd");
        $dumpvars(0, tb_xc7a35t_mini);

        key2_n    = 1'b0; // hold reset
        key3_n    = 1'b0; // demo mode
        dsd_clk_i = 1'b0;
        dsd_l_i   = 1'b0;
        dsd_r_i   = 1'b0;
        cycles    = 0;
        saw_activity = 0;
        saw_demo_led = 0;

        repeat (30) @(posedge clk_50m);
        key2_n = 1'b1; // release reset

        // Run long enough for POR + CIC warmup + LED stretch
        for (cycles = 0; cycles < 200_000; cycles = cycles + 1) begin
            @(posedge clk_50m);
            // led is active-low on pins; demo flag is led_on[1] => led[1]==0
            if (led[1] == 1'b0)
                saw_demo_led = 1;
            // activity LED led[2]==0 when stretching
            if (led[2] == 1'b0)
                saw_activity = 1;
        end

        $display("demo_led=%0d activity=%0d i2s_sck_toggling check via ws=%b",
                 saw_demo_led, saw_activity, i2s_ws_o);

        if (saw_demo_led && saw_activity) begin
            $display("PASS: XC7A35T mini board top demo path alive");
            $finish;
        end else begin
            $display("FAIL: demo_led=%0d activity=%0d", saw_demo_led, saw_activity);
            $finish;
        end
    end

    initial begin
        #(50_000_000); // 50 ms watchdog
        $display("FAIL: watchdog");
        $finish;
    end

endmodule
