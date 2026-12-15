###############################################################################
# JSilicon Timing Constraints
# Target: 100 MHz (10ns period) - Low Power Configuration
# FreePDK45 Process
###############################################################################

#==============================================================================
# 1. CLOCK DEFINITION
#==============================================================================

# Primary clock: 100 MHz
create_clock -name clk -period 10.0 [get_ports clk]

# Clock uncertainty (jitter + skew)
set_clock_uncertainty 0.8 [get_clocks clk]

# Clock transition (slew rate)
set_clock_transition 0.3 [get_clocks clk]

# Clock latency (estimated pre-CTS)
set_clock_latency -source -min 0.5 [get_clocks clk]
set_clock_latency -source -max 1.0 [get_clocks clk]

#==============================================================================
# 2. INPUT/OUTPUT DELAYS
#==============================================================================

# Input delays (40% of clock period for relaxed timing)
set_input_delay -clock clk -max 4.0 [all_inputs]
set_input_delay -clock clk -min 1.0 [all_inputs]

# Output delays (40% of clock period)
set_output_delay -clock clk -max 4.0 [all_outputs]
set_output_delay -clock clk -min 1.0 [all_outputs]

# Remove delays from clock and reset ports
remove_input_delay [get_ports clk]
remove_output_delay [get_ports clk]

if { [sizeof_collection [get_ports rst_n]] > 0 } {
    remove_input_delay [get_ports rst_n]
}

#==============================================================================
# 3. PHYSICAL CONSTRAINTS
#==============================================================================

# Driving cell for inputs (low power - weaker driver)
set_driving_cell -lib_cell BUFX1 -library gscl45nm [all_inputs]

# Load on outputs (50 fF = 0.05 pF)
set_load 0.05 [all_outputs]

# Input transition time (relaxed for low power)
set_input_transition 0.3 [all_inputs]

#==============================================================================
# 4. DESIGN RULE CONSTRAINTS
#==============================================================================

# Maximum transition time (1000 ps - relaxed)
set_max_transition 1.0 [current_design]

# Maximum fanout (relaxed)
set_max_fanout 30 [current_design]

# Maximum capacitance on outputs
set_max_capacitance 1.0 [all_outputs]

# Minimum capacitance
set_min_capacitance 0.01 [all_outputs]

#==============================================================================
# 5. OPERATING CONDITIONS (FIXED)
#==============================================================================

# Use same corner for both min and max
set_operating_conditions -min TYPICAL -min_library gscl45nm \
                         -max TYPICAL -max_library gscl45nm

#==============================================================================
# 6. AREA CONSTRAINTS
#==============================================================================

# Minimize area
set_max_area 0

#==============================================================================
# 7. FALSE PATHS
#==============================================================================

# Reset is asynchronous
if { [sizeof_collection [get_ports rst_n]] > 0 } {
    set_false_path -from [get_ports rst_n]
}

###############################################################################
# End of constraints
###############################################################################
