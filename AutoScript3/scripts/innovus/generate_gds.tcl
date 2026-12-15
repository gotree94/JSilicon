set DESIGN_NAME "tt_um_Jsilicon"
set project_root [file normalize ../../]

# PDK settings (env-first)
if {[info exists ::env(PDK_NAME)] && $::env(PDK_NAME) ne ""} { set pdk_name $::env(PDK_NAME) } else { set pdk_name "gpdk045" }
if {[info exists ::env(TECH_GDS_MAP)] && $::env(TECH_GDS_MAP) ne ""} { set map_file $project_root/$::env(TECH_GDS_MAP) } else { set map_file $project_root/tech/gds/gscl45nm.map }

puts "========================================="
puts "GDS Generation"
puts "========================================="
puts "Design: $DESIGN_NAME"
puts "PDK:    $pdk_name"
puts "Root:   $project_root"
puts ""

# Restore database
puts "Loading design database..."
set enc_file "jsilicon_final.enc.dat"

if { ![file exists $enc_file] } {
    puts "ERROR: Database file not found: $enc_file"
    puts "Current directory: [pwd]"
    puts "Files in directory:"
    catch { exec ls -la }
    exit 1
}

puts "Restoring design from: $enc_file"
restoreDesign $enc_file $DESIGN_NAME

if { [dbGet top.name] == "" } {
    puts "ERROR: Failed to restore design"
    exit 1
}
puts "  Design restored: [dbGet top.name]"
puts ""

fit

# RC Extraction - SKIPPED unless a QRC tech is provided
puts "========================================="
puts "RC Extraction"
puts "========================================="
if {[info exists ::env(QRC_TECH)] && $::env(QRC_TECH) ne "" && [file exists $project_root/$::env(QRC_TECH)]} {
    puts "Using QRC tech: $::env(QRC_TECH)"
    # setExtractRCMode -effortLevel medium -engine postRoute -qrcCmd ... (customize per site)
    catch { extractRC }
} else {
    puts "WARNING: Skipping extractRC (no QRC_TECH configured)"
    puts "Using post-route timing from design database"
}
puts ""

# Write SPEF and SDF from existing data
set extraction_dir $project_root/results/extraction
file mkdir $extraction_dir

puts "Writing SPEF from design database..."
set spef_file $extraction_dir/tt_um_Jsilicon.spef
catch { rcOut -spef $spef_file }
if { [file exists $spef_file] } { puts "  SPEF written: $spef_file" } else { puts "  WARNING: SPEF not generated" }

puts "Writing SDF..."
set sdf_file $extraction_dir/tt_um_Jsilicon.sdf
catch { write_sdf -version 3.0 $sdf_file }
if { [file exists $sdf_file] } { puts "  SDF written: $sdf_file" } else { puts "  WARNING: SDF not generated" }

puts "  Extraction step complete"
puts ""

# Final Reports
puts "========================================="
puts "Final Reports"
puts "========================================="
set final_dir $project_root/reports/final
file mkdir $final_dir

puts "Generating timing report..."
catch { report_timing -late > $final_dir/timing_summary.rpt }
puts "Generating power report..."
catch { report_power > $final_dir/power.rpt }
puts "Generating area report..."
catch { report_area > $final_dir/area.rpt }
puts "Generating summary report..."
catch { summaryReport -outfile $final_dir/summary.rpt }

puts "  Reports generated"
puts ""

# GDS Streamout
puts "========================================="
puts "GDS Streamout"
puts "========================================="

set gds_dir $project_root/results/gds
file mkdir $gds_dir

puts "Setting GDS layer mapping..."
set gds_file $gds_dir/tt_um_Jsilicon.gds

if { [file exists $map_file] } {
    puts "Using map file: $map_file"
    catch {
        streamOut $gds_file \
            -mapFile $map_file \
            -libName $DESIGN_NAME \
            -structureName $DESIGN_NAME \
            -units 1000 \
            -mode ALL
    }
} else {
    puts "Map file not found ($map_file), using default mapping..."
    catch {
        streamOut $gds_file \
            -libName $DESIGN_NAME \
            -structureName $DESIGN_NAME \
            -units 1000 \
            -mode ALL
    }
}

# GDS check
if { [file exists $gds_file] } {
    set file_size [file size $gds_file]
    set file_size_kb [expr {$file_size / 1024}]
    set file_size_mb [expr {$file_size / 1024 / 1024}]
    puts ""
    puts "  GDS file created successfully"
    puts "  File: $gds_file"
    if { $file_size_mb > 0 } { puts "  Size: ${file_size_mb} MB" } else { puts "  Size: ${file_size_kb} KB" }
    if { $file_size < 1000 } { puts "  WARNING: GDS file is very small - may be incomplete" }
} else {
    puts "ERROR: GDS file was not created"
    puts "Alternative: use DEF at $project_root/results/def/tt_um_Jsilicon.def"
}

puts ""
puts "========================================="
puts "GDS GENERATION COMPLETE"
puts "========================================="
puts ""
puts "Output files:"
puts "  GDS:  $gds_file"
if { [file exists $spef_file] } { puts "  SPEF: $spef_file" }
if { [file exists $sdf_file] }  { puts "  SDF:  $sdf_file" }
puts ""

exit
