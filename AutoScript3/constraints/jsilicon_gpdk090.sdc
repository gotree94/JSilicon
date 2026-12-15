###############################################################################
# JSilicon Timing Constraints - GPDK090
# NOTE: LIB_NAME/DRV_CELL/operating conditions below are PLACEHOLDERS.
#       Edit to match the actual .lib you place in tech/lib/gpdk090.lib
#       (check cell names and operating condition names inside the .lib).
###############################################################################

# 1. CLOCK
create_clock -name clk -period 10.0 [get_ports clk]
set_clock_uncertainty 0.8 [get_clocks clk]
set_clock_transition 0.3 [get_clocks clk]
set_clock_latency -source -min 0.5 [get_clocks clk]
set_clock_latency -source -max 1.0 [get_clocks clk]

# 2. I/O DELAYS
set_input_delay  -clock clk -max 4.0 [all_inputs]
set_input_delay  -clock clk -min 1.0 [all_inputs]
set_output_delay -clock clk -max 4.0 [all_outputs]
set_output_delay -clock clk -min 1.0 [all_outputs]
remove_input_delay  [get_ports clk]
remove_output_delay [get_ports clk]
if { [sizeof_collection [get_ports rst_n]] > 0 } { remove_input_delay [get_ports rst_n] }

# 3. PHYSICAL  (EDIT: library/cell name must exist in your .lib)
set_driving_cell -lib_cell BUFX1 -library gpdk090 [all_inputs]
set_load 0.05 [all_outputs]
set_input_transition 0.3 [all_inputs]

# 4. DESIGN RULES
set_max_transition 1.0 [current_design]
set_max_fanout 30 [current_design]
set_max_capacitance 1.0 [all_outputs]
set_min_capacitance 0.01 [all_outputs]

# 5. OPERATING CONDITIONS  (EDIT: condition/library names must match your .lib)
set_operating_conditions -min TYPICAL -min_library gpdk090 \
                         -max TYPICAL -max_library gpdk090

# 6. AREA
set_max_area 0

# 7. FALSE PATHS
if { [sizeof_collection [get_ports rst_n]] > 0 } { set_false_path -from [get_ports rst_n] }
