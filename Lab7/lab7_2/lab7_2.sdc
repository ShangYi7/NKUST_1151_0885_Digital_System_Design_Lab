# CLOCK_50：50 MHz
create_clock -name clk50 -period 20.000 [get_ports clk]
# LCD 模組內部的慢速時脈 (約 400 Hz 與 10~20 Hz)；資料是慢速變化的文字，和 clk50 之間不做時序檢查
create_generated_clock -name lcd_clk0 -source [get_ports clk] -divide_by 125000 [get_registers {LCD:u_LCD|Clk_Divider:div400|clk_div}]
create_generated_clock -name lcd_clk1 -source [get_ports clk] -divide_by 2500000 [get_registers {LCD:u_LCD|Clk_Divider:div10|clk_div}]
set_clock_groups -asynchronous -group {clk50} -group {lcd_clk0} -group {lcd_clk1}
derive_clock_uncertainty
