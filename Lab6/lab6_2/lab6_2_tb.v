`timescale 1ns/1ps
module lab6_2_tb;
    reg clk = 0, rst = 1; wire ir;
    always #10 clk = ~clk;
`include "check.vh"
`include "lcd_fast.vh"
`include "ir_fast.vh"
    ir_remote remote(ir);
    lab6_2 dut(clk, rst, ir, LCD_DATA, LCD_EN, LCD_RW, LCD_RS);
    localparam [7:0] M = 0, X = 1, C = 2, S = " ";
    localparam [127:0] MEN = 128'd0, OK = "    SUCCESS     ";
    task go(input [7:0] c, input integer n); integer q; begin for (q = 0; q < n; q = q + 1) remote.send(c); end endtask
    integer r; reg [4:0] row;
    initial begin
        #5 rst = 0; #50 rst = 1; lcd_check({16{S}}, {16{S}});
        remote.send(8'h09); lcd_check({{15{S}}, M}, {X, {15{S}}});              // 第一關
        for (r = 0; r < 8; r = r + 1) begin
            row = lcd.cgram[8 + r][4:0]; check(row == dut.u_LCD.cr.data[8 + r][4:0], "CGRAM exit glyph");
        end
        go(8'h04, 2); lcd_check({{15{S}}, M}, {X, {15{S}}});                    // 開始前不能動
        go(8'h18, 1); go(8'h04, 1); lcd_check({{15{S}}, M}, {X, {15{S}}});      // 0x18 不是第一關開始鍵
        go(8'h16, 1); go(8'h02, 1); go(8'h06, 1); lcd_check({{15{S}}, M}, {X, {15{S}}});  // 撞牆
        go(8'h08, 2); lcd_check({16{S}}, {X, {14{S}}, M});
        go(8'h04, 14); lcd_check({16{S}}, {X, M, {14{S}}});
        go(8'h04, 1); lcd_check(MEN, OK);
        go(8'h05, 1); lcd_check({{11{S}}, C, {3{S}}, M}, {X, S, C, {13{S}}});   // 第二關
        go(8'h16, 1); go(8'h04, 1); lcd_check({{11{S}}, C, {3{S}}, M}, {X, S, C, {13{S}}});
        go(8'h18, 1); go(8'h04, 4); lcd_check(MEN, "      FAIL      ");         // 掉進上排裂縫
        go(8'h00, 1); lcd_check({{15{S}}, M}, {X, {15{S}}});                    // 回第一關
        go(8'h16, 1); go(8'h04, 15); go(8'h08, 1); lcd_check(MEN, OK);
        go(8'h00, 1); go(8'h18, 1); go(8'h08, 1); go(8'h04, 13); lcd_check(MEN, "      FAIL      ");
        go(8'h00, 1); go(8'h16, 1); go(8'h08, 1); go(8'h04, 15); go(8'h00, 1);
        go(8'h18, 1); go(8'h04, 3); go(8'h08, 1); go(8'h04, 9); go(8'h02, 1);
        lcd_check({{3{S}}, M, {7{S}}, C, {4{S}}}, {X, S, C, {13{S}}});
        go(8'h04, 3); go(8'h08, 1); lcd_check(MEN, OK);
        go(8'h00, 1); lcd_check(MEN, "    ENDGAME     ");
        go(8'h16, 1); lcd_check(MEN, "    ENDGAME     ");
        rst = 0; #50 rst = 1; lcd_check({16{S}}, {16{S}});
        finish_test("lab6_2");
    end
endmodule
