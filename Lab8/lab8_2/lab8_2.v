// Lab8-2 移動球
// 球半徑 30，只走斜線，碰到邊框反彈並換顏色；SW[1:0] 選四種速度；KEY0 reset
module lab8_2 #(
    parameter CLK_HZ = 50_000_000
)(
    input             clk, rst,
    input      [1:0]  SW,
    output            VGA_HS, VGA_VS,
    output reg [7:0]  VGA_R, VGA_G, VGA_B,
    output            VGA_BLANK_N, VGA_CLOCK
);
    // ---------------- VGA 時序 (老師提供的模組) ----------------
    wire        clk25M;
    wire [12:0] X, Y;
    VGA_Control u_VGA(.clk(clk), .rst(rst), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
                      .VGA_BLANK_N(VGA_BLANK_N), .VGA_CLOCK(VGA_CLOCK),
                      .clk25M(clk25M), .X(X), .Y(Y));

    localparam R       = 30;
    localparam X_MIN   = R, X_MAX = 639 - R;    // 球心能到的範圍
    localparam Y_MIN   = R, Y_MAX = 479 - R;
    localparam START_X = 200, START_Y = 150;

    // 四種速度：每秒 60、120、240、480 個像素
    reg [19:0] limit;
    always @(*) begin
        case (SW)
            2'b00:   limit = CLK_HZ / 60  - 1;
            2'b01:   limit = CLK_HZ / 120 - 1;
            2'b10:   limit = CLK_HZ / 240 - 1;
            default: limit = CLK_HZ / 480 - 1;
        endcase
    end

    reg [19:0] cnt;
    wire       tick = (cnt >= limit);
    always @(posedge clk or negedge rst) begin
        if (!rst)      cnt <= 0;
        else if (tick) cnt <= 0;
        else           cnt <= cnt + 1'b1;
    end

    reg [9:0] objX, objY;       // 球心
    reg       right, down;      // 目前方向
    reg [2:0] color_id;

    // 已經在邊界而且還要往外走 -> 這一步反向
    wire hit_x = right ? (objX >= X_MAX) : (objX <= X_MIN);
    wire hit_y = down  ? (objY >= Y_MAX) : (objY <= Y_MIN);
    wire next_right = right ^ hit_x;
    wire next_down  = down  ^ hit_y;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            objX     <= START_X;
            objY     <= START_Y;
            right    <= 1'b1;
            down     <= 1'b0;
            color_id <= 0;
        end
        else if (tick) begin
            right <= next_right;
            down  <= next_down;
            objX  <= next_right ? objX + 1'b1 : objX - 1'b1;
            objY  <= next_down  ? objY + 1'b1 : objY - 1'b1;
            if (hit_x || hit_y)
                color_id <= (color_id == 3'd6) ? 3'd0 : color_id + 1'b1;
        end
    end

    reg [23:0] ball_color;
    always @(*) begin
        case (color_id)
            3'd0:    ball_color = 24'h0000FF;   // 初始為藍色
            3'd1:    ball_color = 24'hFF0000;
            3'd2:    ball_color = 24'h00FF00;
            3'd3:    ball_color = 24'hFFFF00;
            3'd4:    ball_color = 24'hFF00FF;
            3'd5:    ball_color = 24'h00FFFF;
            default: ball_color = 24'hFFFFFF;
        endcase
    end

    // (X - objX)^2 + (Y - objY)^2 <= R^2 就在球內
    wire [9:0]  dx = (X > objX) ? X - objX : objX - X;
    wire [9:0]  dy = (Y > objY) ? Y - objY : objY - Y;
    wire [20:0] d2 = dx * dx + dy * dy;

    always @(posedge clk25M) begin
        if (!rst)             {VGA_R, VGA_G, VGA_B} <= 24'h000000;
        else if (d2 <= R * R) {VGA_R, VGA_G, VGA_B} <= ball_color;
        else                  {VGA_R, VGA_G, VGA_B} <= 24'h000000;
    end
endmodule
