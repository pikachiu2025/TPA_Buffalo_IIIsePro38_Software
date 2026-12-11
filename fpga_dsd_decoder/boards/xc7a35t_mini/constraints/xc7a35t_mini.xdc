## =============================================================================
## XC7A35T_MINI V1.0  (Artix-7 XC7A35T-2FGG484)
## Constraints for fpga_dsd_decoder board top: xc7a35t_mini_dsd_top
## Pin map taken from board schematic (BANK15/16/14 + KEY/LED pages).
## =============================================================================

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

## -----------------------------------------------------------------------------
## 50 MHz oscillator (BANK15 MRCC) — schematic net CLK_50M
## -----------------------------------------------------------------------------
set_property -dict {PACKAGE_PIN J19 IOSTANDARD LVCMOS33} [get_ports clk_50m]
create_clock -period 20.000 -name clk_50m [get_ports clk_50m]

## -----------------------------------------------------------------------------
## Keys (active low, external pull-up to 3V3)
## KEY2 = Y1, KEY3 = AA1  (user manual + KEY/LED schematic)
## -----------------------------------------------------------------------------
set_property -dict {PACKAGE_PIN Y1  IOSTANDARD LVCMOS33 PULLUP true} [get_ports key2_n]
set_property -dict {PACKAGE_PIN AA1 IOSTANDARD LVCMOS33 PULLUP true} [get_ports key3_n]

## -----------------------------------------------------------------------------
## User LEDs D2..D7 (drive 0 to illuminate; top inverts internally)
## D2=J22  D3=H22  D4=G21  D5=G22  D6=F21  D7=D21
## -----------------------------------------------------------------------------
set_property -dict {PACKAGE_PIN J22 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN H22 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN G21 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN G22 IOSTANDARD LVCMOS33} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN F21 IOSTANDARD LVCMOS33} [get_ports {led[4]}]
set_property -dict {PACKAGE_PIN D21 IOSTANDARD LVCMOS33} [get_ports {led[5]}]

## -----------------------------------------------------------------------------
## J29 GPIO1 audio interface (LVCMOS33, BANK16)
##
##  Signal      Net         Pin   Header
##  dsd_clk_i   GPIO1_0P    F14   J29-2
##  dsd_l_i     GPIO1_2P    D14   J29-6
##  dsd_r_i     GPIO1_12P   B17   J29-7
##  i2s_sck_o   GPIO1_1P    E14   J29-4
##  i2s_ws_o    GPIO1_3P    E16   J29-13
##  i2s_sd_o    GPIO1_4P    D17   J29-15
## -----------------------------------------------------------------------------
set_property -dict {PACKAGE_PIN F14 IOSTANDARD LVCMOS33} [get_ports dsd_clk_i]
set_property -dict {PACKAGE_PIN D14 IOSTANDARD LVCMOS33} [get_ports dsd_l_i]
set_property -dict {PACKAGE_PIN B17 IOSTANDARD LVCMOS33} [get_ports dsd_r_i]

set_property -dict {PACKAGE_PIN E14 IOSTANDARD LVCMOS33} [get_ports i2s_sck_o]
set_property -dict {PACKAGE_PIN E16 IOSTANDARD LVCMOS33} [get_ports i2s_ws_o]
set_property -dict {PACKAGE_PIN D17 IOSTANDARD LVCMOS33} [get_ports i2s_sd_o]

## External DSD bit clock (when not in demo mode). Virtual clock for timing.
## Real DSD64 = 2.8224 MHz (354 ns). Use 400 ns (2.5 MHz) as a conservative
## constraint; override if your source rate differs.
create_clock -period 400.000 -name dsd_clk_ext [get_ports dsd_clk_i]
set_clock_groups -asynchronous -group [get_clocks clk_50m] -group [get_clocks dsd_clk_ext]

## Demo mode generates bit_clk from clk_50m internally — no extra create_clock.
## Ignore timing to/from async keys.
set_false_path -from [get_ports key2_n]
set_false_path -from [get_ports key3_n]
