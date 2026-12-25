# CLOCK_50：50 MHz
create_clock -name clk50 -period 20.000 [get_ports clock]
derive_clock_uncertainty
