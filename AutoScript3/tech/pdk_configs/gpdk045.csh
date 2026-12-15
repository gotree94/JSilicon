# PDK config: GPDK045 / gscl45nm (FreePDK45-based stdcell used in this project)
# Source this from run_rtl2gds.csh:  source tech/pdk_configs/gpdk045.csh

set PDK_NAME      = "gpdk045"
set PDK_LABEL     = "GPDK045 (gscl45nm)"

# Paths are relative to PROJECT_ROOT (JSilicon2)
set TECH_LIB      = "tech/lib/gscl45nm.lib"
set TECH_LEF      = "tech/lef/gscl45nm.lef"
set TECH_GDS_MAP  = "tech/gds/gscl45nm.map"   # optional; leave as-is if not present

# Library / cell names (must match the .lib contents)
set LIB_NAME      = "gscl45nm"
set DRV_CELL      = "BUFX1"
set CTS_BUF_CELLS = "BUFX2 BUFX4"
set CTS_INV_CELLS = "INVX1 INVX2 INVX4"
set FILL_CELLS    = "FILL*"

# Nets
set PWR_NET       = "vdd"
set GND_NET       = "gnd"

# Optional: QRC/pex tech file for extraction (leave empty to skip)
set QRC_TECH      = ""
