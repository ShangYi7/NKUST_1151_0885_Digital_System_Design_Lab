`timescale 1ns/1ps
module lab7_3_tb;
    reg clk = 0, rst = 1; reg [3:1] K = 7; reg [6:0] SW; wire [2:0] LEDG; wire [6:0] HEX7, HEX6;
    wire [19:0] A; wire [15:0] DQ; wire CE, WE, OE, LB, UB;
    always #10 clk = ~clk;
`include "check.vh"
`include "lcd_fast.vh"
    lab7_3 #(.DEB_CNT(4)) dut(clk, rst, K[1], K[2], K[3], SW, LEDG, HEX7, HEX6,
                              LCD_DATA, LCD_EN, LCD_RW, LCD_RS, A, DQ, CE, WE, OE, LB, UB);
    sram_model ram(A, DQ, CE, WE, OE, LB, UB);
    localparam [127:0] B = {16{" "}};
    task press(input integer n); begin K[n] = 0; #400 K[n] = 1; #400; end endtask
    task put(input [6:0] v); begin SW = v; #100 press(1); end endtask
    integer v[0:7]; integer k, j, t, r, n;
    initial begin
        #1 SW = 0; #5 rst = 0; #50 rst = 1; #100 ram.writes = 0; ram.violations = 0;
        lcd_check("  INPUT NUMBER  ", B);
        put(50); check(LEDG == 1 && HEX7 == 7'h12 && HEX6 == 7'h40, "first number");
        put(100); check(LEDG == 1 && HEX7 == 7'h06 && ram.writes == 1, "reject > 99");
        press(3); check(dut.FSM_cs == 0, "need 8 numbers");
        // 20 組：遞增、遞減、重複、亂數；第 0 組多輸入 2 筆測覆蓋
        for (r = 0; r < 20; r = r + 1) begin
            rst = 0; #50 rst = 1; ram.writes = 0;
            for (k = 0; k < 8; k = k + 1) v[k] = r == 0 ? 10 * (k + 1) : r == 1 ? 90 - 10 * k : r == 2 ? 7 : $unsigned($random) % 100;
            if (r == 0) begin v[7] = 99; put(1); put(2); for (k = 2; k < 8; k = k + 1) put(v[k]); put(v[0]); put(v[1]); check(LEDG == 2, "wrap address"); end
            else for (k = 0; k < 8; k = k + 1) put(v[k]);
            for (k = 0; k < 8; k = k + 1) check(ram.mem[k] == v[k], "stored in SRAM");
            press(3); #20000;
            for (k = 0; k < 8; k = k + 1) for (j = 0; j < 7; j = j + 1) if (v[j] < v[j+1]) begin t = v[j]; v[j] = v[j+1]; v[j+1] = t; end
            for (k = 0; k < 8; k = k + 1) check(ram.mem[k] == v[k], "sorted in SRAM");
            check(HEX7 == 7'h3F && HEX6 == 7'h3F, "HEX --");
            for (k = 0; k < (r < 3 ? 9 : 2); k = k + 1) begin
                n = v[k % 8];
                lcd_check({"RANK ", 8'h31 + k[2:0], {10{" "}}},
                          n >= 10 ? {8'h30 + n[7:0] / 8'd10, 8'h30 + n[7:0] % 8'd10, {14{" "}}} : {8'h30 + n[7:0], {15{" "}}});
                press(2);
            end
        end
        check(ram.violations == 0, "SRAM protocol");
        finish_test("lab7_3");
    end
endmodule
