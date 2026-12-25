`timescale 1ns/1ps
module lab8_1_tb;
    reg clk = 0, rst = 1, KEY = 1; reg [11:0] SW;
    always #10 clk = ~clk;
`include "check.vh"
`include "vga.vh"
    lab8_1 #(.DEB_CNT(4)) dut(clk, rst, KEY, SW, VGA_HS, VGA_VS, VGA_R, VGA_G, VGA_B, VGA_BLANK_N, VGA_CLOCK);
    task set(input [1:0] area, input [1:0] ch, input [7:0] v);
        begin SW = {v, ch, area}; #200 KEY = 0; #400 KEY = 1; #400; end
    endtask
    initial begin
        #1 SW = 0; #5 rst = 0; #100 rst = 1;
        check({dut.color[0], dut.color[1], dut.color[2], dut.color[3]} == 0, "reset black");
        set(0, 1, 255); set(1, 2, 255); set(2, 0, 255); set(3, 3, 255);     // 投影片第 23 頁
        vga.wait_frame;
        check(vga.pixel(100, 100) == 24'h00FF00, "00 green"); check(vga.pixel(100, 400) == 24'hFF0000, "01 red");
        check(vga.pixel(500, 100) == 24'h0000FF, "10 blue");  check(vga.pixel(500, 400) == 0, "11 black");
        check(vga.pixel(310, 230) == 24'h00FF00 && vga.pixel(330, 250) == 0, "edges");
        vga.save("lab8_1.ppm");
        set(3, 0, 8'h12); set(3, 1, 8'h34); set(3, 2, 8'h56); check(dut.color[3] == 24'h563412, "mix RGB");
        finish_test("lab8_1");
    end
endmodule
