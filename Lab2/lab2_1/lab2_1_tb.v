`timescale 1ns/1ps
module lab2_1_tb;
    reg [17:0] sw; wire [17:0] ledr; wire [7:0] ledg;
    lab2_1 dut(sw, ledr, ledg);
`include "check.vh"
    integer v, k, n;
    initial begin
        for (v = 0; v < 262144; v = v + 1) begin
            sw = v; n = 0;
            for (k = 0; k < 18; k = k + 1) n = n + v[k];
            #1 check(ledr == sw && ledg == n, "count");
        end
        finish_test("lab2_1");
    end
endmodule
