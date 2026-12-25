`timescale 1ns/1ps
module lab1_3_tb;
    reg clk = 0, reset = 1;  reg [3:0] a = 0, b = 0, c = 0;  wire [15:0] X, Z;
    lab1_3 dut(clk, reset, a, b, c, X, Z);
    always #10 clk = ~clk;
`include "check.vh"
    // 投影片參考波形的輸入，在 clk 負緣換值
    reg [11:0] in [0:9];
    integer ez [0:9]; integer ex [0:9]; integer i;
    initial begin
        in[0]={4'd15,4'd10,4'd5}; in[1]={4'd0,4'd5,4'd10}; in[2]={4'd15,4'd15,4'd0}; in[3]={4'd4,4'd11,4'd1};
        in[4]={4'd6,4'd3,4'd1};   in[5]={4'd15,4'd15,4'd15}; in[6]={4'd2,4'd8,4'd5}; in[7]={4'd0,4'd8,4'd2};
        in[8]={4'd7,4'd7,4'd6};   in[9]={4'd5,4'd4,4'd5};
        ez[0]=750; ez[1]=75; ez[2]=900; ez[3]=240; ez[4]=90; ez[5]=1350; ez[6]=150; ez[7]=80; ez[8]=280; ez[9]=126;
        ex[0]=16250; ex[1]=150; ex[2]=27900; ex[3]=3600; ex[4]=810; ex[5]=27900; ex[6]=1100; ex[7]=576; ex[8]=2940; ex[9]=810;
        repeat (2) @(negedge clk);
        reset = 0;
        for (i = 0; i < 13; i = i + 1) begin
            {a, b, c} = (i < 10) ? in[i] : 12'd0;
            @(negedge clk);
            // 第 i 個上升緣之後：Z 對應前 1 筆、X 對應前 2 筆
            if (i >= 1 && i <= 10) check(Z == ez[i-1], "Z");
            if (i >= 2 && i <= 11) check(X == ex[i-2], "X");
        end
        a = 9; b = 9; c = 9; repeat (4) @(negedge clk);
        #3 reset = 1; #1 check(X == 0 && Z == 0, "async reset");
        finish_test("lab1_3");
    end
endmodule
