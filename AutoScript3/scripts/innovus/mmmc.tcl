set project_root [file normalize ../../]

# PDK settings (env-first, defaults keep legacy gscl45nm behavior)
if {[info exists ::env(TECH_LIB)] && $::env(TECH_LIB) ne ""} { set tech_lib $project_root/$::env(TECH_LIB) } else { set tech_lib $project_root/tech/lib/gscl45nm.lib }
if {[info exists ::env(LIB_NAME)] && $::env(LIB_NAME) ne ""} { set lib_name $::env(LIB_NAME) } else { set lib_name "gscl45nm" }
if {[info exists ::env(PDK_NAME)] && $::env(PDK_NAME) ne ""} { set pdk_name $::env(PDK_NAME) } else { set pdk_name "gpdk045" }
set sdc_file $project_root/work/synthesis/tt_um_Jsilicon_synth.sdc

puts "========================================="
puts "MMMC Configuration"
puts "========================================="
puts "PDK:          $pdk_name (lib=$lib_name)"
puts "Project root: $project_root"
puts "Library:      $tech_lib"
puts "SDC:          $sdc_file"
puts ""

# Library check
if { ![file exists $tech_lib] } {
    puts "ERROR: Library file not found: $tech_lib"
    exit 1
}
puts "\[OK\] Library file found"

# SDC check
if { ![file exists $sdc_file] } {
    puts "WARNING: SDC file not found: $sdc_file"
    puts "Using constraints from synthesis..."
    set sdc_file ""
}

puts ""
puts "Creating library set..."
create_library_set -name LIB_TYPICAL -timing $tech_lib

puts "Creating RC corner..."
create_rc_corner -name RC_TYPICAL \
    -temperature 27 \
    -pre_route_res 1.0 \
    -pre_route_cap 1.0 \
    -pre_route_clock_res 0.0 \
    -pre_route_clock_cap 0.0 \
    -post_route_res 1.0 \
    -post_route_cap 1.0 \
    -post_route_cross_cap 1.0 \
    -post_route_clock_res 0.0 \
    -post_route_clock_cap 0.0

puts "Creating delay corner..."
create_delay_corner -name DELAY_TYPICAL \
    -library_set LIB_TYPICAL \
    -rc_corner RC_TYPICAL

puts "Creating constraint mode..."
if { $sdc_file != "" } {
    create_constraint_mode -name CONSTRAINTS \
        -sdc_files [list $sdc_file]
} else {
    create_constraint_mode -name CONSTRAINTS
}

puts "Creating analysis view..."
create_analysis_view -name VIEW_TYPICAL \
    -constraint_mode CONSTRAINTS \
    -delay_corner DELAY_TYPICAL

puts "Setting analysis view..."
set_analysis_view -setup VIEW_TYPICAL -hold VIEW_TYPICAL

puts ""
puts "========================================="
puts "MMMC Configuration Complete"
puts "========================================="
puts ""
puts "Library Set:      LIB_TYPICAL"
puts "RC Corner:        RC_TYPICAL (27C)"
puts "Delay Corner:     DELAY_TYPICAL"
puts "Constraint Mode:  CONSTRAINTS"
puts "Analysis View:    VIEW_TYPICAL"
puts ""
