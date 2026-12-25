`timescale 1ns/1ps
module lab1_2_tb;
    reg  [3:0] a_x, a_y, b_x, b_y, c_x, c_y, d_x, d_y;
    wire [2:0] A_target, B_target, C_target, D_target, Target_num;
    lab1_2 dut(a_x, a_y, b_x, b_y, c_x, c_y, d_x, d_y, A_target, B_target, C_target, D_target, Target_num);
`include "check.vh"
    function integer model(input integer x, input integer y);
        if      ((x-2)*(x-2)   + (y-4)*(y-4)   <= 4) model = 1;
        else if ((x-13)*(x-13) + (y-2)*(y-2)   <= 4) model = 2;
        else if ((x-5)*(x-5)   + (y-12)*(y-12) <= 4) model = 3;
        else if ((x-11)*(x-11) + (y-8)*(y-8)   <= 4) model = 4;
        else model = 0;
    endfunction
    integer v; integer ea, eb, ec, ed;
    initial begin
        for (v = 0; v < 20000; v = v + 1) begin
            {a_x, a_y, b_x, b_y, c_x, c_y, d_x, d_y} = $random;
            if (v < 256) {a_x, a_y} = v;            // A 走遍所有座標
            #1 ea = model(a_x, a_y); eb = model(b_x, b_y); ec = model(c_x, c_y); ed = model(d_x, d_y);
            check(A_target == ea && B_target == eb && C_target == ec && D_target == ed, "target");
            check(Target_num == (ea!=0)+(eb!=0)+(ec!=0)+(ed!=0), "score");
        end
        // 投影片參考波形第 4 欄：全部命中
        {a_x,a_y,b_x,b_y,c_x,c_y,d_x,d_y} = {4'd14,4'd3,4'd1,4'd5,4'd11,4'd8,4'd7,4'd12};
        #1 check({A_target,B_target,C_target,D_target,Target_num} == {3'd2,3'd1,3'd4,3'd3,3'd4}, "slide");
        finish_test("lab1_2");
    end
endmodule
