`timescale 1ns/1ps
module lab7_2_tb;
    reg clk = 0, rst = 1; reg [6:0] SW; wire ir; wire [6:0] LEDR;
    wire [19:0] A; wire [15:0] DQ; wire CE, WE, OE, LB, UB;
    always #10 clk = ~clk;
`include "check.vh"
`include "lcd_fast.vh"
`include "ir_fast.vh"
    ir_remote remote(ir);
    lab7_2 dut(clk, rst, ir, SW, LEDR, LCD_DATA, LCD_EN, LCD_RW, LCD_RS, A, DQ, CE, WE, OE, LB, UB);
    sram_model ram(A, DQ, CE, WE, OE, LB, UB);
    localparam [127:0] B = {16{" "}};
    integer k;
    task digits(input [15:0] d); for (k = 7; k >= 0; k = k - 1) remote.send({6'd0, d[k*2 +: 2]}); endtask
    task store(input [3:0] a, input [15:0] d);
        begin SW[0] = 1; #100 SW[6:3] = a; digits(d); SW[1] = 0; #100 SW[0] = 0; #100 SW[0] = 1; #100 SW[1] = 1; end
    endtask
    initial begin
        #1 SW = 7'b1100_0_1_1; #5 rst = 0; #50 rst = 1; lcd_check(B, B);
        #1 ram.writes = 0; ram.violations = 0;
        check(LEDR == 7'b1100_000, "LEDR address");
        remote.send(8'h18); lcd_check(B, B);                        // 還沒開機
        remote.send(8'h12); lcd_check("     START      ", B);
        remote.send(8'h18); lcd_check("SET PASSWORD    ", "WIFI 12         ");
        remote.send(8'h18); lcd_check("SET PASSWORD    ", "WIFI 12         ");   // 沒輸入不能跳
        SW[1] = 0; SW[0] = 0; #200 SW[0] = 1; SW[1] = 1; check(ram.writes == 0, "no write before 8 digits");
        for (k = 0; k < 5; k = k + 1) remote.send(2);
        remote.send(8'h05); check(LEDR[2:0] == 5, "5 digits");      // 5 不是 0~3
        remote.send(8'h18); check(dut.state == 2, "need 8 digits");
        rst = 0; #50 rst = 1; remote.send(8'h12); remote.send(8'h18);
        store(12, 16'hAAAA);                                        // 22222222
        store(8,  16'h1B1B);                                        // 01230123
        store(3,  16'h0000);
        remote.send(8'h03); store(3, 16'h1B1B);                     // 第 9 個以後從頭覆蓋：變成 30123012
        check(ram.writes == 4 && ram.violations == 0, "SRAM writes");
        check(ram.mem[12] == 16'hAAAA && ram.mem[8] == 16'h1B1B, "SRAM content");
        remote.send(8'h18); SW = 7'b1000_0_1_0;
        lcd_check("WIFI 8  IS SAVED", "        01230123");
        SW[6:3] = 12; lcd_check("WIFI 12 IS SAVED", "        22222222");
        SW[0] = 1;    lcd_check("WIFI 12 IS SAVED", "        33333333");
        SW[0] = 0; SW[1] = 0; #200 check(WE == 1, "read only outside SET"); SW[1] = 1;
        remote.send(8'h0F); lcd_check("WIFI 12         ", "YOUR PASSWORD   ");
        remote.send(8'h18); lcd_check("FAIL    22222222", B);       // 沒輸入
        remote.send(8'h10); lcd_check("CLEAN           ", B); remote.send(8'h18);
        digits(16'h6666); remote.send(8'h18); lcd_check("FAIL    22222222", "        12121212");
        remote.send(8'h10); check(dut.code == 0, "CLEAN clears"); remote.send(8'h18);
        digits(16'hAAAA); remote.send(8'h18); lcd_check("SUCCESS 22222222", "        22222222");
        SW[6:3] = 8;  lcd_check("FAIL    01230123", "        22222222");
        SW[6:3] = 12; lcd_check("SUCCESS 22222222", "        22222222");
        remote.send(8'h10); remote.send(8'h13); lcd_check("DONE            ", B);
        remote.send(8'h12); lcd_check("DONE            ", B);
        rst = 0; #50 rst = 1; lcd_check(B, B); check(dut.state == 0, "reset -> IDLE");
        check(ram.writes == 4 && ram.violations == 0, "no extra writes");
        finish_test("lab7_2");
    end
endmodule
