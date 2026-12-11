# Create / rebuild Vivado project for XC7A35T_MINI DSD decoder
# Usage (from any cwd):
#   vivado -mode batch -source fpga_dsd_decoder/boards/xc7a35t_mini/vivado/create_project.tcl

set script_dir [file normalize [file dirname [info script]]]
set board_dir  [file normalize [file join $script_dir ..]]
set root_dir   [file normalize [file join $board_dir ../..]]
set proj_dir   [file join $script_dir dsd_decoder_mini]
set proj_name  dsd_decoder_mini

# Prefer 35T; change to xc7a50tfgg484-2 if your module is 50T
set part xc7a35tfgg484-2

file mkdir $proj_dir
create_project $proj_name $proj_dir -part $part -force

set_property target_language Verilog [current_project]
set_property default_lib work [current_project]

# ---- RTL ----
set rtl_files [list \
  [file join $root_dir rtl dsd_bit_mapper.v] \
  [file join $root_dir rtl cic_decimator.v] \
  [file join $root_dir rtl dsd_channel.v] \
  [file join $root_dir rtl i2s_transmitter.v] \
  [file join $root_dir rtl dsd_decoder.v] \
  [file join $board_dir rtl demo_sdm.v] \
  [file join $board_dir rtl xc7a35t_mini_dsd_top.v] \
]

add_files -norecurse $rtl_files
set_property top xc7a35t_mini_dsd_top [current_fileset]

# ---- Constraints ----
add_files -fileset constrs_1 -norecurse \
  [file join $board_dir constraints xc7a35t_mini.xdc]

puts "Project created: $proj_dir/$proj_name.xpr"
puts "Part: $part"
puts "Next: open GUI or run build.tcl for synth/impl/bitstream"
