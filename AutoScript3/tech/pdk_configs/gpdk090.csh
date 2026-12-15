# PDK config: GPDK090 (gpdk090_v4.6)
# Source this from run_rtl2gds.csh:  source tech/pdk_configs/gpdk090.csh
# NOTE: Adjust LIB_NAME/DRV_CELL/CTS/FILL to match the actual .lib you place in TECH_LIB.

set PDK_NAME      = "gpdk090"
set PDK_LABEL     = "GPDK090 (gpdk090_v4.6)"

# Paths are relative to PROJECT_ROOT (JSilicon2)
set TECH_LIB      = "tech/lib/gpdk090.lib"
set TECH_LEF      = "tech/lef/gpdk090.lef"
set TECH_GDS_MAP  = "tech/gds/gpdk090.map"   # optional

# Library / cell names (MUST match your .lib) - placeholders, verify with your library
set LIB_NAME      = "gpdk090"
set DRV_CELL      = "BUFX1"
set CTS_BUF_CELLS = "BUFX2 BUFX4"
set CTS_INV_CELLS = "INVX1 INVX2 INVX4"
set FILL_CELLS    = "FILL*"

# Nets
set PWR_NET       = "vdd"
set GND_NET       = "gnd"

# Optional: QRC/pex tech file for extraction (leave empty to skip)
set QRC_TECH      = ""
