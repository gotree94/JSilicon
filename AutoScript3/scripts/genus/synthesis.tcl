puts "========================================="
puts "JSilicon Synthesis"
puts "========================================="

set project_root [file normalize ../../]

# PDK settings (env-first, defaults keep legacy gscl45nm behavior)
if {[info exists ::env(TECH_LIB)] && $::env(TECH_LIB) ne ""} { set tech_lib $project_root/$::env(TECH_LIB) } else { set tech_lib $project_root/tech/lib/gscl45nm.lib }
if {[info exists ::env(TECH_LEF)] && $::env(TECH_LEF) ne ""} { set tech_lef $project_root/$::env(TECH_LEF) } else { set tech_lef $project_root/tech/lef/gscl45nm.lef }
if {[info exists ::env(LIB_NAME)] && $::env(LIB_NAME) ne ""} { set lib_name $::env(LIB_NAME) } else { set lib_name "gscl45nm" }
if {[info exists ::env(PDK_NAME)]  && $::env(PDK_NAME)  ne ""} { set pdk_name $::env(PDK_NAME)  } else { set pdk_name "gpdk045" }
set src_dir $project_root/src

puts "PDK: $pdk_name (lib=$lib_name)"
puts "LIB: $tech_lib"
puts "LEF: $tech_lef"

# File checks
if { ![file exists $tech_lib] } {
    puts "ERROR: Library file not found: $tech_lib"
    exit 1
}
if { ![file exists $tech_lef] } {
    puts "ERROR: LEF file not found: $tech_lef"
    exit 1
}

puts "Reading timing library..."
read_libs $tech_lib

puts "Reading LEF file..."
read_physical -lef $tech_lef

puts "Reading RTL files..."
set_db init_hdl_search_path $src_dir

set rtl_files {alu.v fsm.v inst.v pc.v regfile.v switch.v uart.v jsilicon.v}
foreach file $rtl_files {
    if { ![file exists $src_dir/$file] } {
        puts "ERROR: RTL file not found: $src_dir/$file"
        exit 1
    }
}

read_hdl -sv {
    alu.v
    fsm.v
    inst.v
    pc.v
    regfile.v
    switch.v
    uart.v
    jsilicon.v
}

puts "Elaborating design..."
elaborate tt_um_Jsilicon

if { [sizeof_collection [get_designs tt_um_Jsilicon]] == 0 } {
    puts "ERROR: Elaboration failed"
    exit 1
}

puts "Reading SDC constraints..."
# Prefer PDK-specific SDC, then generic, then fall back to a default clock
set sdc_candidates [list \
    $project_root/constraints/jsilicon_${pdk_name}.sdc \
    $project_root/constraints/jsilicon.sdc]
set sdc_file ""
foreach cand $sdc_candidates {
    if { [file exists $cand] } { set sdc_file $cand; break }
}
if { $sdc_file ne "" } {
    puts "  Using SDC: $sdc_file"
    read_sdc $sdc_file
} else {
    puts "WARNING: No SDC file found, creating default clock constraint..."
    create_clock -name clk -period 10.0 [get_ports clk]
}

puts "Setting synthesis options..."
set_db syn_generic_effort medium
set_db syn_map_effort medium
set_db syn_opt_effort medium
set_db syn_global_effort medium

# DFT / LP options
set_db lp_insert_clock_gating false
set_db use_tiehilo_for_const duplicate

puts "Phase 1: Generic Synthesis"
syn_generic
if { [sizeof_collection [get_designs tt_um_Jsilicon]] == 0 } {
    puts "ERROR: Generic synthesis failed"
    exit 1
}

puts "Phase 2: Technology Mapping"
syn_map
if { [sizeof_collection [get_designs tt_um_Jsilicon]] == 0 } {
    puts "ERROR: Technology mapping failed"
    exit 1
}

puts "Phase 3: Optimization"
syn_opt

puts "Generating Reports..."
set report_dir $project_root/reports/synthesis
file mkdir $report_dir

redirect $report_dir/area.rpt {report_area}
redirect $report_dir/gates.rpt {report_gates}
redirect $report_dir/power.rpt {report_power}
redirect $report_dir/timing.rpt {report_timing -nworst 10}
redirect $report_dir/qor.rpt {report_qor}
redirect $report_dir/summary.rpt {report_summary}

puts "Writing Output Files..."
set netlist_dir $project_root/results/netlist
set timing_dir $project_root/results/timing
set work_dir $project_root/work/synthesis

file mkdir $netlist_dir
file mkdir $timing_dir
file mkdir $work_dir

set netlist_file $netlist_dir/tt_um_Jsilicon_synth.v
write_hdl > $netlist_file
if { ![file exists $netlist_file] } {
    puts "ERROR: Failed to write netlist"
    exit 1
}
puts "  Written: $netlist_file"

set sdc_out $work_dir/tt_um_Jsilicon_synth.sdc
write_sdc > $sdc_out
if { ![file exists $sdc_out] } {
    puts "WARNING: Failed to write SDC"
} else {
    puts "  Written: $sdc_out"
}

set sdf_file $timing_dir/tt_um_Jsilicon_synth.sdf
write_sdf -timescale ns -nonegchecks -recrem split -edges check_edge -setuphold split > $sdf_file
if { ![file exists $sdf_file] } {
    puts "WARNING: Failed to write SDF"
} else {
    puts "  Written: $sdf_file"
}

set db_file $work_dir/tt_um_Jsilicon_synth.db
write_db $db_file
if { ![file exists $db_file] } {
    puts "WARNING: Failed to write database"
} else {
    puts "  Written: $db_file"
}

puts ""
puts "========================================="
puts "SYNTHESIS COMPLETE!"
puts "========================================="
puts ""
puts "Output files:"
puts "  Netlist: $netlist_file"
puts "  SDC:     $sdc_out"
puts "  SDF:     $sdf_file"
puts "  DB:      $db_file"
puts ""

exit
