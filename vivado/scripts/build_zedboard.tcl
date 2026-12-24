# Rebuild the ZedBoard design with Vivado 2025.2.
set root [file normalize [file join [file dirname [info script]] .. ..]]
set work [file join $root output vivado-build]
set ppa [file join $root output ppa]
set bitout [file join $root output bitstream]
file mkdir $work $ppa $bitout
cd $work
set game_mem [file join $root tb vectors doom_game.mem]
file copy -force $game_mem [file join $work doom_game.mem]
create_project -in_memory -part xc7z020clg484-1
set rtl [glob -nocomplain -directory [file join $root rtl] */*.v]
if {[llength $rtl] == 0} {error "No RTL files found"}
add_files -norecurse [concat $rtl [list $game_mem]]
add_files -fileset constrs_1 -norecurse [list [file join $root constraints zedboard_doom.xdc]]
set_property top zedboard_doom_top [current_fileset]
update_compile_order -fileset sources_1
synth_design -top zedboard_doom_top -part xc7z020clg484-1
set frame_d [get_pins -quiet -hier -filter {NAME =~ */frames_to_cpu/sync1_reg/D}]
set level_d [get_pins -quiet -hier -filter {NAME =~ */level_meta_reg*/D}]
if {[llength $frame_d] != 1 || [llength $level_d] != 2} {
    error "Expected one frame and two level synchronizer input pins"
}
read_xdc [list [file join $root constraints zedboard_cdc.xdc]]
opt_design
place_design
phys_opt_design
route_design
report_utilization -file [file join $ppa utilization.rpt]
report_timing_summary -file [file join $ppa timing_summary.rpt]
report_drc -file [file join $ppa drc.rpt]
report_power -file [file join $ppa power.rpt]
write_checkpoint -force [file join $work routed.dcp]
set worst [get_timing_paths -delay_type max -max_paths 1]
set hold [get_timing_paths -delay_type min -max_paths 1]
if {[llength $worst] && [llength $hold] &&
    [get_property SLACK [lindex $worst 0]] >= 0 &&
    [get_property SLACK [lindex $hold 0]] >= 0} {
    write_bitstream -force [file join $bitout zedboard_doom.bit]
} else {
    puts "Timing did not pass. Bitstream generation skipped."
}
exit
