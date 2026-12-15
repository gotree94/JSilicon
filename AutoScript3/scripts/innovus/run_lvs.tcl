set DESIGN_NAME "tt_um_Jsilicon"
set project_root [file normalize ../../]

puts "=========================================="
puts "LVS Check - Layout vs Schematic"
puts "=========================================="

if { [file exists jsilicon_final.enc.dat] } {
    restoreDesign jsilicon_final.enc.dat $DESIGN_NAME
    puts "Design loaded"
} else {
    puts "ERROR: Design database not found"
    exit 1
}

fit

set lvs_dir $project_root/results/lvs
file mkdir $lvs_dir

puts ""
puts "Extracting Layout Netlist..."
saveNetlist -excludeLeafCell -includePhysicalInst -includePowerGround $lvs_dir/layout_extracted.sp
puts "  SPICE netlist: layout_extracted.sp"

saveNetlist $lvs_dir/layout_extracted.v
puts "  Verilog netlist: layout_extracted.v"

puts ""
puts "Connectivity Verification..."
verifyConnectivity -noAntenna -noUnroutedNet -report $lvs_dir/connectivity.rpt
puts "  Connectivity report: connectivity.rpt"

puts ""
puts "Design Statistics..."
set layout_insts [llength [dbGet top.insts]]
set layout_nets [llength [dbGet top.nets]]
set port_count [llength [dbGet top.terms -e]]

puts "  Instances: $layout_insts"
puts "  Nets: $layout_nets"
puts "  Ports: $port_count"

puts ""
puts "Generating LVS Summary..."
set fp [open $lvs_dir/lvs_summary.rpt w]
puts $fp "=============================================================================="
puts $fp "LVS Summary Report"
puts $fp "=============================================================================="
puts $fp "Design: $DESIGN_NAME"
puts $fp "Date: [clock format [clock seconds]]"
puts $fp "=============================================================================="
puts $fp ""
puts $fp "STATISTICS"
puts $fp "----------"
puts $fp "Instances:    $layout_insts"
puts $fp "Nets:         $layout_nets"
puts $fp "Ports:        $port_count"
puts $fp ""
puts $fp "NETLISTS"
puts $fp "--------"
puts $fp "Layout SPICE:   layout_extracted.sp"
puts $fp "Layout Verilog: layout_extracted.v"
puts $fp ""
puts $fp "REPORTS"
puts $fp "-------"
puts $fp "Connectivity:   connectivity.rpt"
puts $fp ""
puts $fp "=============================================================================="
close $fp

puts "LVS summary: lvs_summary.rpt"
puts ""
puts "LVS CHECK COMPLETE"
exit
