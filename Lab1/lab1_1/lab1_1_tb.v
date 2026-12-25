`timescale 1ns/1ps
module lab1_1_tb;
    reg  [14:0] data;  wire [3:0] Index;
    lab1_1 dut(.data(data), .Index(Index));
`include "check.vh"
    integer v, k, want;
    initial begin
        // 全部 32768 種輸入都檢查
        for (v = 0; v < 32768; v = v + 1) begin
            data = v; want = 15;
            for (k = 14; k >= 0 && want == 15; k = k - 1) if (v[k]) want = k;
            #1 check(Index == want, "Index");
        end
        finish_test("lab1_1");
    end
endmodule
