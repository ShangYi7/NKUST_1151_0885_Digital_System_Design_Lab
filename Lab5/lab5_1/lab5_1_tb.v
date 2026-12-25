`timescale 1ns/1ps
module lab5_1_tb;
    reg clk = 0, rst = 1; reg [1:0] SW;
    always #10 clk = ~clk;
`include "check.vh"
`include "lcd_fast.vh"
    lab5_1 #(.STUDENT_ID1("A123456789"), .STUDENT_ID2("B987654321"), .SLOW_CNT(20000), .FAST_CNT(8000))
        dut(clk, rst, SW, LCD_DATA, LCD_EN, LCD_RW, LCD_RS);
    integer k, t0; reg [127:0] a, b;
    initial begin
        #1 SW = 2'b10; #5 rst = 0; #50 rst = 1;
        a = "A123456789      "; b = "B987654321      ";
        lcd_check(a, b);
        #2000000 lcd_check(a, b);       // SW[1]=1 不動
        SW = 2'b00;
        for (k = 0; k < 17; k = k + 1) begin
            @(dut.lcd_line1); t0 = $time;
            a = {a[119:0], a[127:120]}; b = {b[119:0], b[127:120]};
            lcd_check(a, b);
        end
        @(dut.lcd_line1); t0 = $time; @(dut.lcd_line1) check(($time - t0) / 20 == 20000, "slow speed");
        SW = 2'b01; @(dut.lcd_line1); t0 = $time; @(dut.lcd_line1) check(($time - t0) / 20 == 8000, "fast speed");
        SW = 2'b11; a = dut.lcd_line1; #1000000 check(a == dut.lcd_line1, "hold");
        rst = 0; #50 rst = 1; SW = 2'b10; lcd_check("A123456789      ", "B987654321      ");
        finish_test("lab5_1");
    end
endmodule
