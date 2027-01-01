# Tool-only timing target: 100 MHz. Not a board pin assignment.
create_clock -name core_clk -period 10.000 [get_ports clk]
