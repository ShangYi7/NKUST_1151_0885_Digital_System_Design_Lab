`timescale 1ns/1ps
module lab11_tb;
    reg clk = 0, rst = 1, KEY3 = 1; wire ir;
    always #10 clk = ~clk;
`include "check.vh"
`include "vga.vh"
`include "ir_fast.vh"
    ir_remote remote(ir);
    lab11 #(.CLK_HZ(1600), .DEB_CNT(4)) dut(clk, rst, KEY3, ir, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_CLOCK, VGA_R, VGA_G, VGA_B);
    task key(input [7:0] c);        // 直接給解碼後的按鍵，節省模擬時間
        begin @(negedge clk) force dut.ir_press = 1; force dut.key_code = c; @(negedge clk) release dut.ir_press; release dut.key_code; end
    endtask
    task speed; begin KEY3 = 0; #400 KEY3 = 1; #400; end endtask
    // 把目前這一格移到第 c 行並等它落地固定
    task drop(input integer c);
        begin
            wait (dut.state == 2);
            while (dut.col > c) key(8'h14);
            while (dut.col < c) key(8'h18);
            wait (dut.state != 2); wait (dut.state == 2 || dut.state == 5); @(negedge clk);
        end
    endtask
    integer k, t0, r;
    initial begin
        #5 rst = 0; #100 rst = 1;
        #100000 check(dut.state == 0, "wait for start"); key(8'h14); check(dut.state == 0, "0x14 does not start");
        remote.send(8'h12); check(dut.state == 2 && dut.col == 4, "starts at column 4");
        for (k = 0; k < 4; k = k + 1) begin
            @(dut.row); t0 = $time; @(dut.row) check(($time - t0) / 20 == (800 >> k), "four speeds");
            rst = 0; #100 rst = 1; for (r = 0; r <= k; r = r + 1) speed; key(8'h12);
        end
        rst = 0; #100 rst = 1; speed; speed; speed; key(8'h12); #100;
        for (k = 0; k < 8; k = k + 1) key(8'h14); check(dut.col == 0, "left wall");
        for (k = 0; k < 14; k = k + 1) key(8'h18); check(dut.col == 9, "right wall");
        drop(9); check(dut.board[19] == 10'b10_0000_0000, "locked on floor");
        drop(9); check(dut.board[18] == 10'b10_0000_0000, "stacks");
        drop(0); drop(0); drop(0);
        for (k = 1; k < 8; k = k + 1) drop(k);
        check(dut.board[19] == 10'b10_1111_1111, "9 of 10 filled");
        force dut.fall_cnt = 0; vga.wait_frame; vga.save("lab11_play.ppm"); release dut.fall_cnt;
        check(vga.pixel(100, 100) == 24'hFFFFFF && vga.pixel(600, 100) == 24'hFFFFFF, "white sides");
        check(vga.pixel(202 + 12, 19 * 24 + 12) == 24'hFFFFFF && vga.pixel(202 + 8 * 24 + 12, 19 * 24 + 12) == 0, "blocks drawn");
        check(vga.pixel(202 + 24, 200) == 24'h505050, "grid");
        drop(8);
        check(dut.board[19] == 10'b10_0000_0001 && dut.board[18] == 10'b00_0000_0001 && dut.board[17] == 0, "row cleared, above drops");
        // 落下途中旁邊有方塊時不能穿過去
        wait (dut.state == 2); while (dut.col > 1) key(8'h14); wait (dut.row == 19); key(8'h14); check(dut.col == 1, "blocked by neighbour");
        rst = 0; #100 rst = 1; check(dut.board[19] == 0 && dut.state == 0, "reset clears"); speed; speed; speed; key(8'h12);
        for (k = 0; k < 20; k = k + 1) begin check(dut.state != 5, "still playing"); drop(4); end
        check(dut.state == 5, "game over at top");
        for (k = 0; k < 20; k = k + 1) check(dut.board[k] == 10'b00_0001_0000, "full column of 20");
        #200000 key(8'h12); #1000 check(dut.state == 5, "stays over");
        vga.wait_frame; vga.save("lab11_over.ppm");
        finish_test("lab11");
    end
endmodule
