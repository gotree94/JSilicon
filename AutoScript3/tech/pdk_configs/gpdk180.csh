# PDK config: GPDK180 (gpdk180_v3.3)
# Source this from run_rtl2gds.csh:  source tech/pdk_configs/gpdk180.csh
# NOTE: Adjust LIB_NAME/DRV_CELL/CTS/FILL to match the actual .lib you place in TECH_LIB.

set PDK_NAME      = "gpdk180"
set PDK_LABEL     = "GPDK180 (gpdk180_v3.3)"

# Paths are relative to PROJECT_ROOT (JSilicon2)
set TECH_LIB      = "tech/lib/gpdk180.lib"
set TECH_LEF      = "tech/lef/gpdk180.lef"
set TECH_GDS_MAP  = "tech/gds/gpdk180.map"   # optional

# Library / cell names (MUST match your .lib) - placeholders, verify with your library
set LIB_NAME      = "gpdk180"
set DRV_CELL      = "BUFX1"
set CTS_BUF_CELLS = "BUFX2 BUFX4"
set CTS_INV_CELLS = "INVX1 INVX2 INVX4"
set FILL_CELLS    = "FILL*"

# Nets
set PWR_NET       = "vdd"
set GND_NET       = "gnd"

# Optional: QRC/pex tech file for extraction (leave empty to skip)
set QRC_TECH      = ""
