`timescale 1ns/1ps
module lab10_tb;
    reg clk = 0, rst = 1, KEY1 = 1; reg [1:0] SW; wire ir;
    always #10 clk = ~clk;
`include "check.vh"
`include "vga.vh"
`include "lcd_fast_vga.vh"
`include "ir_fast.vh"
    ir_remote remote(ir);
    lab10 #(.SEC_CNT(60000), .MOVE_CNT(20), .FLASH_CNT(6000), .DEB_CNT(4)) dut(clk, rst, KEY1, SW, ir,
        LCD_DATA, LCD_EN, LCD_RW, LCD_RS, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_CLOCK, VGA_R, VGA_G, VGA_B);
    task start; begin KEY1 = 0; #400 KEY1 = 1; #400; end endtask
    integer k, d, g, s, x, y, minx, maxx, miny, maxy, jumps, t0;
    function integer pts(input integer q);
        pts = q <= 100 ? 100 : q <= 400 ? 50 : q <= 900 ? 40 : q <= 1600 ? 30 : q <= 2500 ? 20 : q <= 3600 ? 10 : q <= 4900 ? 5 : -5;
    endfunction
    initial begin
        #1 SW = 0; #5 rst = 0; #100 rst = 1;
        lcd_check("TIME:60  SHOT:10", "MODE1 SCORE:   0");
        SW = 2; lcd_check("TIME:60  SHOT:10", "MODE3 SCORE:   0"); SW = 0;
        remote.send(4); remote.send(5); check(dut.ax == 320 && dut.shots == 10, "locked before start");
        vga.wait_frame; vga.save("lab10_start.ppm");
        check(vga.pixel(322, 240) == 24'hFFFFFF, "cross"); check(vga.pixel(322 + 65, 240) == 24'hFF0000, "ring 1 red");
        check(vga.pixel(322 + 55, 240) == 24'h0060FF, "ring 2 blue"); check(vga.pixel(322 + 80, 240) == 0, "background");
        // 模式 1：滿分 10 x 100
        start; remote.send(8'h05);
        check(dut.score == 100 && dut.shots == 9, "bullseye");
        remote.send(4); remote.send(4); remote.send(2); remote.send(8); remote.send(6);
        check(dut.ax == 306 && dut.ay == 240, "aim moves");
        remote.send(6); for (k = 0; k < 8; k = k + 1) remote.send(5);
        lcd_check({"TIME:", digit(dut.time_left / 10), digit(dut.time_left), "  SHOT: 1"}, "MODE1 SCORE: 900");
        remote.send(5); lcd_check("   GAME  OVER   ", "   SCORE:1000   ");
        remote.send(4); check(dut.ax == 320 && dut.state == 2, "locked after game over");
        // 各環分數：把準心擺到不同距離射擊
        s = 0; SW = 0;
        for (k = 0; k < 80; k = k + 1) begin
            if (k % 10 == 0) begin start; s = 0; check(dut.state == 1 && dut.score == 0 && dut.shots == 10, "KEY1 restarts"); end
            wait (k < 60 || !dut.flashing);
            @(negedge clk) dut.ax = 320 + (k < 78 ? k : 200); dut.ay = 240 - (k % 7) * 3;
            d = (dut.ax - 320) * (dut.ax - 320) + (240 - dut.ay) * (240 - dut.ay); g = pts(d);
            s = s + g; if (s < 0) s = 0;
            @(negedge clk) force dut.ir_press = 1; force dut.key_code = 8'h05;
            @(negedge clk) release dut.ir_press; release dut.key_code;
            @(negedge clk) check(dut.score == s, "score by distance"); check(dut.flashing == (dut.flash_cnt != 0), "flash");
            if (g > 0) check(dut.flash_cnt > 5990, "flash starts"); else check(!dut.flashing, "miss: no flash");
            #100;
        end
        // 模式 2、3：走遍範圍；模式 4：會跳位置
        for (k = 1; k < 4; k = k + 1) begin
            rst = 0; #100 rst = 1; SW = k; #100 start;
            minx = 999; maxx = 0; miny = 999; maxy = 0; jumps = 0; x = dut.tx; y = dut.ty;
            repeat (26000) begin
                repeat (10) @(negedge clk);
                d = dut.tx; d = d - x; if (d > 5 || d < -5) jumps = jumps + 1; x = dut.tx; y = dut.ty;
                if (x < minx) minx = x; if (x > maxx) maxx = x; if (y < miny) miny = y; if (y > maxy) maxy = y;
            end
            check(minx >= 70 && maxx <= 569 && miny >= 70 && maxy <= 409, "target inside screen");
            if (k == 1) check(maxx - minx > 480 && miny == 240 && maxy == 240 && jumps == 0, "mode 2 left-right");
            if (k == 2) check(maxx - minx > 480 && maxy - miny > 330 && jumps == 0, "mode 3 bounce");
            if (k == 3) check(jumps >= 1, "mode 4 random");
        end
        // 時間到
        dut.time_left = 1; wait (dut.state == 2); #1000 check(dut.tx == 320 && dut.ax == 320, "time up, back to centre");
        // 閃爍畫面
        SW = 0; start; @(negedge clk) force dut.flash_cnt = 100; vga.wait_frame; vga.save("lab10_flash.ppm");
        check(vga.pixel(322 + 55, 240) == 24'hFFFF00 && vga.pixel(322 + 65, 240) == 24'hFFFF00, "yellow flash");
        finish_test("lab10");
    end
endmodule
