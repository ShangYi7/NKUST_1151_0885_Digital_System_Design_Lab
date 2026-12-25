`timescale 1ns/1ps
module lab7_1_tb;
    reg [14:0] SW; wire [15:0] LEDR, DQ; wire [19:0] A; wire CE, WE, OE, LB, UB;
    lab7_1 dut(SW, LEDR, A, DQ, CE, WE, OE, LB, UB);
    sram_model ram(A, DQ, CE, WE, OE, LB, UB);
`include "check.vh"
    task wr(input [3:0] a, input hi, input [7:0] d);
        begin SW[0] = 1; #50 SW = {d, a, hi, 1'b0, 1'b1}; #50 SW[0] = 0; #50 SW[0] = 1; #50; end
    endtask
    integer k;
    initial begin
        SW = 15'b1; #100 ram.writes = 0; ram.violations = 0;   // 忽略模擬剛開始的 x
        for (k = 0; k < 16; k = k + 1) begin wr(k, 0, 8'h30 + k); wr(k, 1, 8'hF0 - k); end
        SW[1] = 1; #50 SW[0] = 0;
        for (k = 0; k < 16; k = k + 1) begin
            SW[6:3] = k; #50 check(LEDR == {8'hF0 - k[7:0], 8'h30 + k[7:0]}, "read back 16 bits");
        end
        wr(5, 0, 8'hAA); SW[1] = 1; #50 SW[0] = 0; #50 check(LEDR == {8'hEB, 8'hAA}, "only low byte changed");
        SW[0] = 1; #50 check(LEDR == 0, "disabled");
        check(ram.violations == 0 && ram.writes == 33, "sram protocol");
        finish_test("lab7_1");
    end
endmodule
