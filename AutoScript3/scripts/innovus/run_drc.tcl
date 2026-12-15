set DESIGN_NAME "tt_um_Jsilicon"
set project_root [file normalize ../../]

puts "=========================================="
puts "DRC Check - Design Rule Verification"
puts "=========================================="

if { [file exists jsilicon_final.enc.dat] } {
    restoreDesign jsilicon_final.enc.dat $DESIGN_NAME
    puts "Design loaded"
} else {
    puts "ERROR: Design database not found"
    exit 1
}

fit

set drc_dir $project_root/reports/drc
file mkdir $drc_dir

puts ""
puts "Running Geometry DRC..."
verifyGeometry -report $drc_dir/geometry_detailed.rpt
puts "  Geometry report: geometry_detailed.rpt"

puts ""
puts "Running Connectivity DRC..."
verifyConnectivity -report $drc_dir/connectivity_drc.rpt
puts "  Connectivity report: connectivity_drc.rpt"

puts ""
puts "Generating DRC Summary..."
set fp [open $drc_dir/drc_summary.rpt w]
puts $fp "=============================================================================="
puts $fp "DRC Summary Report"
puts $fp "=============================================================================="
puts $fp "Design: $DESIGN_NAME"
puts $fp "Date: [clock format [clock seconds]]"
puts $fp "Technology: FreePDK45 (gscl45nm)"
puts $fp "=============================================================================="
puts $fp ""
puts $fp "CHECKS PERFORMED"
puts $fp "----------------"
puts $fp "Geometry DRC:     geometry_detailed.rpt"
puts $fp "Connectivity DRC: connectivity_drc.rpt"
puts $fp ""
puts $fp "RESULTS"
puts $fp "-------"
puts $fp "See detailed reports for violation counts"
puts $fp ""
puts $fp "=============================================================================="
puts $fp "NOTE: For production tapeout, formal DRC with Calibre/Assura is required."
puts $fp "=============================================================================="
close $fp

puts "DRC summary: drc_summary.rpt"
puts ""
puts "DRC CHECK COMPLETE"
exit
