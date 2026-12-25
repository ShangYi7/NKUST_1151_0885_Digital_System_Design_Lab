// Lab1-2 Target：判斷四個座標各擊中哪個標靶(半徑 2，邊緣算擊中)，並輸出總分
module lab1_2(
    input  [3:0] a_x, a_y,
    input  [3:0] b_x, b_y,
    input  [3:0] c_x, c_y,
    input  [3:0] d_x, d_y,
    output [2:0] A_target, B_target, C_target, D_target,
    output [2:0] Target_num
);
    hit_check u_a(.x(a_x), .y(a_y), .target(A_target));
    hit_check u_b(.x(b_x), .y(b_y), .target(B_target));
    hit_check u_c(.x(c_x), .y(c_y), .target(C_target));
    hit_check u_d(.x(d_x), .y(d_y), .target(D_target));

    // 擊中(號碼不為 0)就加 1 分
    assign Target_num = {2'b00, A_target != 0} + {2'b00, B_target != 0}
                      + {2'b00, C_target != 0} + {2'b00, D_target != 0};
endmodule

// 單一座標的命中判斷；四個標靶彼此不重疊，所以最多命中一個
module hit_check(
    input      [3:0] x, y,
    output reg [2:0] target
);
    // (x-a)^2 + (y-b)^2 <= r^2，r = 2
    function in_circle;
        input [3:0] px, py, a, b;
        reg   [3:0] dx, dy;     // 差的絕對值，避免無號數相減變成很大的數
        begin
            dx = (px > a) ? px - a : a - px;
            dy = (py > b) ? py - b : b - py;
            in_circle = ({5'd0, dx} * dx + {5'd0, dy} * dy) <= 9'd4;
        end
    endfunction

    always @(*) begin
        if      (in_circle(x, y, 4'd2,  4'd4 )) target = 3'd1;
        else if (in_circle(x, y, 4'd13, 4'd2 )) target = 3'd2;
        else if (in_circle(x, y, 4'd5,  4'd12)) target = 3'd3;
        else if (in_circle(x, y, 4'd11, 4'd8 )) target = 3'd4;
        else                                    target = 3'd0;
    end
endmodule
