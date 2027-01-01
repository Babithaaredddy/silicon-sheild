# Usage (Vivado Tcl Console): source {C:/Users/anish/Desktop/SiliconShield-Lite/scripts/create_project.tcl}
# Creates an isolated project under build/vivado, not in another repository.
set root [file normalize [file join [file dirname [info script]] ..]]
set build [file join $root build vivado]
file mkdir $build
# Artix-7 target for tool-only synthesis. Change part if your lab uses another part.
if {[info exists ::env(SILICONSHIELD_PART)]} {
    set part $::env(SILICONSHIELD_PART)
} else {
    set part xc7a35tcpg236-1
}
create_project -force siliconshield_lite $build -part $part
add_files -norecurse [glob [file join $root rtl *.v]]
add_files -fileset sim_1 -norecurse [glob [file join $root tb *.sv]]
add_files -fileset constrs_1 -norecurse [file join $root constraints siliconshield.xdc]
set_property top siliconshield_lite [get_filesets sources_1]
set_property top tb_siliconshield [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "SiliconShield Lite project created at $build"
