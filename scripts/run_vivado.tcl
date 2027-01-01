# Run in a Vivado Tcl shell: vivado -mode batch -source scripts/run_vivado.tcl
set script_dir [file dirname [file normalize [info script]]]
source [file join $script_dir create_project.tcl]
set report_dir [file join $root results vivado]
file mkdir $report_dir
# Run the complete self-checking behavioral simulation.
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
# Inspect the simulator log for ALL TESTS PASSED before claiming verification.
# Generate real synthesis reports for this machine/part/version.
launch_runs synth_1 -jobs 2
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {
    error "Synthesis did not finish successfully; inspect run log."
}
open_run synth_1
report_utilization -file [file join $report_dir utilization_synth.rpt]
report_timing_summary -file [file join $report_dir timing_synth.rpt]
puts "Synthesis reports saved in $report_dir. Check actual timing and simulator log."
