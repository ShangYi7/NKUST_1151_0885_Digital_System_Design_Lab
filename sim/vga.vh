    wire VGA_HS, VGA_VS, VGA_BLANK_N, VGA_CLOCK; wire [7:0] VGA_R, VGA_G, VGA_B;
    vga_monitor vga(VGA_CLOCK, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_R, VGA_G, VGA_B);
    initial dut.u_VGA.clk25M = 0;       // FPGA 上電為 0，模擬要自己給初值
