`timescale 1ns/1ps
module lab6_1_tb;
    reg clk = 0, rst = 1; wire ir; wire [17:0] LEDR;
    always #10 clk = ~clk;
`include "check.vh"
`include "lcd_fast.vh"
`include "ir_fast.vh"
    ir_remote remote(ir);
    lab6_1 dut(clk, rst, ir, LEDR, LCD_DATA, LCD_EN, LCD_RW, LCD_RS);
    function [7:0] key(input [7:0] c);
        case (c) "A": key=8'h0F; "B": key=8'h13; "C": key=8'h10; "(": key=1; ")": key=2; "*": key=3;
                 "[": key=4; "]": key=5; "+": key=6; "{": key=7; default: key=8; endcase
    endfunction
    integer k;
    // 輸入一串 (靠右的字串，前面的 0 跳過)，按顯示結果後比對
    task try(input [127:0] s, input [127:0] shown, input [127:0] res, input good);
        begin
            remote.send(8'h17);
            for (k = 15; k >= 0; k = k - 1) if (s[k*8 +: 8] != 0) remote.send(key(s[k*8 +: 8]));
            lcd_check(shown, {16{" "}}); check(LEDR == 0, "LED off while typing");
            remote.send(8'h16);
            lcd_check(shown, res); check(LEDR == (good ? 18'h3FFFF : 0), "LEDR result");
        end
    endtask
    localparam [127:0] F = "false           ";
    initial begin
        #5 rst = 0; #50 rst = 1; #100000;
        remote.send(8'h16); lcd_check({16{" "}}, "error           "); check(LEDR == 0, "error LED");
        try("(A+B)*C",          "(A+B)*C         ", "true():1[]:0{}:0", 1);
        try("([(A)])",          "([(A)])         ", "true():2[]:1{}:0", 1);
        try("A*B*C",            "A*B*C           ", "true():0[]:0{}:0", 1);
        try("{A}+[B]*(C)",      "{A}+[B]*(C)     ", "true():1[]:1{}:1", 1);
        try("(((((((A)))))))",  "(((((((A))))))) ", "true():7[]:0{}:0", 1);
        try("A*+B",             "A*+B            ", F, 0);
        try("(A]",              "(A]             ", F, 0);
        try("([A)]",            "([A)]           ", F, 0);
        try("(A",               "(A              ", F, 0);
        try("A)",               "A)              ", F, 0);
        try("()",               "()              ", F, 0);
        try("AB",               "AB              ", F, 0);
        try("A(B)",             "A(B)            ", F, 0);
        try("A+",               "A+              ", F, 0);
        try("+A",               "+A              ", F, 0);
        try("((((((((((((((((", "((((((((((((((((", F, 0);
        // 16 個字元都用滿，再輸入會覆蓋第一個
        try("A+B+C+A+B+C+(A)*", "A+B+C+A+B+C+(A)*", F, 0);
        remote.send(8'h01); remote.send(8'h0F); lcd_check("(AB+C+A+B+C+(A)*", {16{" "}});
        remote.send(8'h17); lcd_check({16{" "}}, {16{" "}}); check(LEDR == 0, "clear");
        remote.send(8'h09); lcd_check({16{" "}}, {16{" "}});
        finish_test("lab6_1");
    end
endmodule
