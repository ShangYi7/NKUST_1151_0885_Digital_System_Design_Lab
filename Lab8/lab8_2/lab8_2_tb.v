`timescale 1ns/1ps
module lab8_2_tb;
    reg clk = 0, rst = 1; reg [1:0] SW;
    always #10 clk = ~clk;
`include "check.vh"
`include "vga.vh"
    lab8_2 #(.CLK_HZ(4800)) dut(clk, rst, SW, VGA_HS, VGA_VS, VGA_R, VGA_G, VGA_B, VGA_BLANK_N, VGA_CLOCK);
    integer x, y, x0, y0, c, k, t0, bounces, minx, maxx, miny, maxy, ox, oy, od; reg r, d;
    initial begin
        #1 SW = 0; #5 rst = 0; #100 rst = 1; x = dut.objX; y = dut.objY;
        force dut.cnt = 0; vga.wait_frame; vga.save("lab8_2.ppm"); release dut.cnt;
        check(vga.pixel(x + 2, y) == 24'h0000FF && vga.pixel(x + 40, y) == 0 && vga.pixel(5, 5) == 0, "blue ball");
        c = 0; for (k = 0; k < 640 * 480; k = k + 1) if (vga.frame[k] == 24'h0000FF) c = c + 1;
        check(c > 2750 && c < 2900, "area = pi*30^2");      // 約 2827
        for (k = 0; k < 4; k = k + 1) begin
            SW = k; @(dut.objX); t0 = $time; @(dut.objX) check(($time - t0) / 20 == (80 >> k), "four speeds");
        end
        bounces = 0; minx = 999; maxx = 0; miny = 999; maxy = 0;
        for (k = 0; k < 20000; k = k + 1) begin
            x0 = dut.objX; y0 = dut.objY; r = dut.right; d = dut.down; c = dut.color_id;
            @(dut.objX); #1 x = dut.objX; y = dut.objY;
            check((x - x0 == 1 || x0 - x == 1) && (y - y0 == 1 || y0 - y == 1), "diagonal step");
            check((dut.color_id != c) == (r != dut.right || d != dut.down), "colour changes on bounce");
            if (r != dut.right || d != dut.down) bounces = bounces + 1;
            if (x < minx) minx = x; if (x > maxx) maxx = x; if (y < miny) miny = y; if (y > maxy) maxy = y;
        end
        check(minx == 30 && maxx == 609 && miny == 30 && maxy == 449, "stays on screen, touches edges");
        check(bounces > 60, "bounces");
        finish_test("lab8_2");
    end
endmodule
