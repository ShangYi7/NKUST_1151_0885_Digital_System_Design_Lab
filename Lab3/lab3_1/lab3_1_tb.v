`timescale 1ns/1ps
module lab3_1_tb;
    reg clock = 0, reset = 1, in = 0;  wire [6:0] out;
    lab3_1 dut(clock, reset, in, out);
    always #10 clock = ~clock;
`include "check.vh"
    function [6:0] seg(input integer n);
        case (n) 0: seg=7'h40; 1: seg=7'h79; 2: seg=7'h24; 3: seg=7'h30; 4: seg=7'h19; default: seg=7'h12; endcase
    endfunction
    task one_second;        // 直接把除頻計數器跳到快滿，省去等待
        begin
            repeat (2) begin
                @(negedge clock) dut.u_Frequency_Divider.conts = 24999999;
                @(negedge clock);
            end
        end
    endtask
    integer k; reg [23:0] seq0, seq1;
    initial begin
        #5 reset = 0; #20 check(out == seg(0), "reset"); reset = 1;
        seq0 = 24'h123450; seq1 = 24'h315420;
        for (k = 5; k >= 0; k = k - 1) begin one_second; check(out == seg(seq0[k*4 +: 4]), "in=0"); end
        in = 1;
        for (k = 5; k >= 0; k = k - 1) begin one_second; check(out == seg(seq1[k*4 +: 4]), "in=1"); end
        one_second; #3 reset = 0; #1 check(out == seg(0), "async reset");
        reset = 1;
        repeat (100) @(negedge clock); check(out == seg(0), "hold within 1s");
        finish_test("lab3_1");
    end
endmodule
