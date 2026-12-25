`timescale 1ns/1ps
module lab5_2_tb;
    reg clk = 0, rst = 1, Button = 1; reg [3:0] SW; wire ir;
    always #10 clk = ~clk;
`include "check.vh"
`include "lcd_fast.vh"
`include "ir_fast.vh"
    ir_remote remote(ir);
    lab5_2 #(.DEB_CNT(4)) dut(clk, rst, ir, Button, SW, LCD_DATA, LCD_EN, LCD_RW, LCD_RS);
    task press; begin Button = 0; #400 Button = 1; #400; end endtask
    function [7:0] key(input integer v); key = v < 10 ? v : v == 10 ? 8'h0F : v == 11 ? 8'h13 : 8'h10; endfunction
    function [7:0] asc(input integer v); asc = v < 10 ? "0" + v : "A" + v - 10; endfunction
    integer v, s;
    initial begin
        #1 SW = 0; #5 rst = 0; #50 rst = 1;
        lcd_check({16{" "}}, {16{" "}});
        press; lcd_check({16{" "}}, {16{" "}});                     // 沒輸入就加密
        for (v = 1; v <= 4; v = v + 1) remote.send(v);
        remote.send(8'h12);                                         // 無關按鍵
        remote.send(8'h0F); remote.send(8'h13); remote.send(8'h10); remote.send(5);
        lcd_check("   1234ABC5     ", {16{" "}});
        SW = 1; press; lcd_check("   1234ABC5     ", "   2345BC06     ");
        SW = 0; press; lcd_check("   1234ABC5     ", "   1234ABC5     ");
        SW = 7; lcd_check("   1234ABC5     ", "   1234ABC5     ");   // 只改 SW 不會變
        remote.send(6); remote.send(6);
        lcd_check("   1234ABC566   ", {16{" "}});
        remote.send(6); lcd_check("   6234ABC566   ", {16{" "}});
        remote.send(6); lcd_check("   6634ABC566   ", {16{" "}});
        SW = 15; press; lcd_check("   6634ABC566   ", "   8856C01788   ");
        // 13 個數值 x 16 種位移
        for (v = 0; v < 13; v = v + 1) for (s = 0; s < 16; s = s + 1)
            check(dut.to_ascii(dut.caesar(v, s)) == asc((v + s) % 13), "caesar table");
        rst = 0; #50 rst = 1; lcd_check({16{" "}}, {16{" "}});
        finish_test("lab5_2");
    end
endmodule
