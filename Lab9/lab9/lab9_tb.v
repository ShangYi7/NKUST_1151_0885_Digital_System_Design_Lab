`timescale 1ns/1ps
module lab9_tb;
    reg clk = 0, rst = 1, KEY1 = 1; reg [1:0] SW; wire ir;
    always #10 clk = ~clk;
`include "check.vh"
`include "vga.vh"
`include "lcd_fast_vga.vh"
`include "ir_fast.vh"
    ir_remote remote(ir);
    lab9 #(.SEC_CNT(200000), .MOVE_CNT(40), .DEB_CNT(4)) dut(clk, rst, KEY1, SW, ir, LCD_DATA, LCD_EN, LCD_RW, LCD_RS,
        VGA_HS, VGA_VS, VGA_BLANK_N, VGA_CLOCK, VGA_R, VGA_G, VGA_B);
    task start; begin KEY1 = 0; #400 KEY1 = 1; #400; end endtask
    integer k, p, x, y, t0, moved; reg [19:0] f;
    initial begin
        #1 SW = 0; #5 rst = 0; #100 rst = 1;
        lcd_check("     START      ", "TIMR:10 POINT:00");
        SW = 1; lcd_check("     START      ", "TIMR:30 POINT:00");
        SW = 3; lcd_check("     START      ", "TIMR:90 POINT:00");
        SW = 2; lcd_check("     START      ", "TIMR:60 POINT:00");
        remote.send(6); #50000 check(dut.px == 310 && dut.py == 230, "cannot move before start");
        vga.wait_frame; check(vga.pixel(322, 240) == 24'hFF0000 && vga.pixel(300, 240) == 0, "player centred");
        start; #1000 check(dut.food_on && dut.state == 1, "gaming, food on");
        lcd_check("     GAMING     ", {"TIMR:60 POINT:00"});
        // 穿牆：四個方向各走超過一圈
        force dut.food_on = 0;
        remote.send(4); #400 x = dut.px; #8000 check((x - dut.px + 621) % 621 == 10, "left, keeps going");
        wait (dut.px == 0);   @(dut.px) check(dut.px == 620, "left wrap");
        remote.send(6); wait (dut.px == 620); @(dut.px) check(dut.px == 0, "right wrap");
        remote.send(2); wait (dut.py == 0);   @(dut.py) check(dut.py == 460, "up wrap");
        remote.send(8); wait (dut.py == 460); @(dut.py) check(dut.py == 0, "down wrap");
        release dut.food_on;
        // 吃食物 25 次：把小精靈擺到食物左邊，往右撞上去
        rst = 0; #100 rst = 1; SW = 3; #100 start; remote.send(6);
        for (k = 1; k <= 25; k = k + 1) begin
            wait (dut.food_on); @(negedge clk);
            check(dut.fx <= 630 && dut.fy <= 470, "food on screen"); f = {dut.fx, dut.fy}; p = dut.point;
            @(negedge clk) dut.py = dut.fy > 460 ? 460 : dut.fy;
            dut.px = dut.fx >= 25 ? dut.fx - 25 : dut.fx + 600;
            t0 = $time; wait (dut.point != p || $time > t0 + 100000) ; #100;
            check(dut.point == p + 1, "+1 point"); check(dut.food_on && {dut.fx, dut.fy} != f, "new food");
        end
        t0 = dut.time_left; @(dut.time_left) check(dut.time_left == t0 - 1, "count down");
        dut.time_left = 2; wait (dut.state == 2); #100 x = dut.px; y = dut.py;
        remote.send(2); #50000 check(dut.px == x && dut.py == y, "frozen");
        lcd_check("   GAME OVER    ", {"TIMR:00 POINT:", digit(dut.point / 10), digit(dut.point)});
        start; check(dut.state == 2, "only reset leaves OVER");
        vga.wait_frame; vga.save("lab9.ppm");
        check(vga.pixel(dut.fx + 7, dut.fy + 5) == 24'h00FF00, "food drawn");
        rst = 0; #100 rst = 1; #100 check(dut.state == 0 && dut.point == 0 && dut.px == 310, "reset");
        finish_test("lab9");
    end
endmodule
