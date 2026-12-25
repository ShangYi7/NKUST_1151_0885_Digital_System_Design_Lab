# CLOCK_50：50 MHz
create_clock -name clk50 -period 20.000 [get_ports clk]
# VGA 用的 25 MHz，由 clk50 除 2 (暫存器輸出)
create_generated_clock -name clk25 -source [get_ports clk] -divide_by 2 [get_registers {VGA_Control:u_VGA|clk25M}]
derive_clock_uncertainty
