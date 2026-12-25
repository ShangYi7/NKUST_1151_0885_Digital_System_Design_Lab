`timescale 1ns/1ps
module lab4_2_tb;
    reg clock = 0, reset = 0, key1 = 1, key3 = 1;
    wire [17:0] ledr; wire [6:0] hex3, hex2, hex1, hex0;
    // 1 秒 = 1000 clocks、0.01 秒 = 10 clocks、除彈跳 4 clocks
    lab4_2 #(.SEC_CNT(1000), .TICK_CNT(10), .DEB_CNT(4)) dut(clock, reset, key1, key3, ledr, hex3, hex2, hex1, hex0);
    always #10 clock = ~clock;
`include "check.vh"
    localparam [27:0] NONE = {7'h48, 7'h40, 7'h48, 7'h06}, ZERO = {4{7'h40}};
    wire [27:0] hex = {hex3, hex2, hex1, hex0};
    task press1; begin @(negedge clock) key1 = 0; repeat (12) @(negedge clock); key1 = 1; repeat (12) @(negedge clock); end endtask
    task press3; begin @(negedge clock) key3 = 0; repeat (12) @(negedge clock); key3 = 1; repeat (12) @(negedge clock); end endtask
    integer t0, r, prev, differ; real secs;
    initial begin
        #55 reset = 1; repeat (3000) @(negedge clock);
        check(ledr == 0 && hex == ZERO, "idle stays");
        press3; check(hex == ZERO && dut.state == 0, "KEY3 ignored before start");
        differ = 0; prev = 0;
        press1;
        for (r = 0; r < 12; r = r + 1) begin
            check(ledr == 0 && hex == ZERO, "waiting: dark, 0000");
            check(dut.target != 0, "random 1~15");
            if (r > 0 && dut.target != prev) differ = 1;
            prev = dut.target; t0 = $time;
            wait (ledr == 18'h3FFFF);
            secs = ($time - t0) / 20000.0;
            check(secs > prev - 0.1 && secs < prev + 0.1, "delay = random seconds");
            repeat (1234 + r * 7) @(negedge clock);
            press3;
            check(ledr == 0, "stop: LED off");
            // 約 123~133 個 0.01 秒
            check(dut.d3 == 0 && dut.d2 == 1 && dut.d1 >= 2 && dut.d1 <= 3, "reaction time 1.2x s");
            t0 = {dut.d3, dut.d2, dut.d1, dut.d0}; repeat (500) @(negedge clock);
            check(t0 == {dut.d3, dut.d2, dut.d1, dut.d0}, "time frozen");
            repeat (r * 3 + 1) @(negedge clock);
            press3;
        end
        check(differ, "random changes");
        press3; check(hex == NONE && ledr == 0, "false start NONE");
        repeat (20000) @(negedge clock); check(hex == NONE, "NONE stays");
        press3; check(hex == ZERO, "restart after NONE");
        wait (ledr == 18'h3FFFF); repeat (25000) @(negedge clock);
        check(ledr == 0 && hex == {7'h24, 7'h40, 7'h40, 7'h40}, "timeout 20.00");
        reset = 0; #1 check(hex == ZERO && ledr == 0, "reset");
        finish_test("lab4_2");
    end
endmodule
