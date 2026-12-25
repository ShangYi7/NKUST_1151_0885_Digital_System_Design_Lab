`timescale 1ns/1ps
module lab4_3_tb;
    reg clock = 0, reset = 0, key3 = 1; reg [1:0] sw;
    wire [17:0] ledr; wire [6:0] hex3, hex2, hex1, hex0;
    lab4_3 #(.CLK_HZ(16000), .DEB_CNT(4)) dut(clock, reset, key3, sw, ledr, hex3, hex2, hex1, hex0);
    always #10 clock = ~clock;
`include "check.vh"
    task press; begin @(negedge clock) key3 = 0; repeat (12) @(negedge clock); key3 = 1; repeat (12) @(negedge clock); end endtask
    integer k, old, e, t0; reg [17:0] l;
    initial begin
        #1 sw = 0; #54 check(ledr == 1 && dut.score == 0, "reset"); reset = 1;
        // 四種頻率：每格 8000/4000/2000/1000 clocks
        for (k = 0; k < 4; k = k + 1) begin
            sw = k; @(ledr); l = ledr; t0 = $time; @(ledr);
            check(($time - t0) / 20 == (8000 >> k), "frequency");
            check(ledr == {l[16:0], l[17]}, "rotate left");
        end
        // 走遍 18 個位置，每個位置按一次
        sw = 0; force dut.score = 500; @(negedge clock); release dut.score;
        for (k = 0; k < 18; k = k + 1) begin
            @(ledr); old = dut.score; press;
            e = ledr[15] ? 10 : (ledr[17] | ledr[16] | ledr[14] | ledr[13]) ? 5 : -5;
            check(dut.score == old + e, "score by position");
        end
        force dut.score = 0; @(negedge clock); release dut.score;
        wait (ledr[3]); press; check(dut.score == 0, "floor 0");
        force dut.score = 995; @(negedge clock); release dut.score;
        wait (ledr[15]); press; check(dut.score == 1000, "cap 1000");
        check({hex3, hex2, hex1, hex0} == {7'h79, 7'h40, 7'h40, 7'h40}, "HEX 1000");
        wait (ledr[16]); press; check(dut.score == 1000, "stay 1000");
        force dut.score = 385; #1 check({hex3, hex2, hex1, hex0} == {7'h40, 7'h30, 7'h00, 7'h12}, "HEX 0385");
        finish_test("lab4_3");
    end
endmodule
