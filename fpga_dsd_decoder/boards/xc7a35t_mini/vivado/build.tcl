# Batch synth → impl → bitstream
#   vivado -mode batch -source fpga_dsd_decoder/boards/xc7a35t_mini/vivado/build.tcl

set script_dir [file normalize [file dirname [info script]]]
source [file join $script_dir create_project.tcl]

launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
  error "Synthesis failed"
}

open_run synth_1
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 4 [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 33 [current_design]

launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
  error "Implementation / bitstream failed"
}

set bitfile [file join $proj_dir $proj_name.runs impl_1 xc7a35t_mini_dsd_top.bit]
puts "Bitstream: $bitfile"
