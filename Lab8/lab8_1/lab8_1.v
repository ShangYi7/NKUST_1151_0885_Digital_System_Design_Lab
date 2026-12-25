// Lab8-1 調色盤
// SW[1:0] 區域 (00 左上、01 左下、10 右上、11 右下)
// SW[3:2] 寫入哪個顏色 (00 B、01 G、10 R、11 不寫)   SW[11:4] 顏色數值
// KEY3 確認輸入   KEY0 reset (全黑)
module lab8_1 #(
    parameter DEB_CNT = 500_000
)(
    input             clk, rst,
    input             KEY,                  // KEY3
    input      [11:0] SW,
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

    wire enter;
    key_press #(.LIMIT(DEB_CNT)) u_key(.clk(clk), .rst(rst), .key(KEY), .pressed(enter));

    // 主要控制：四個區域各一組 {R, G, B}
    reg [23:0] color [3:0];
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            color[0] <= 24'h000000;
            color[1] <= 24'h000000;
            color[2] <= 24'h000000;
            color[3] <= 24'h000000;
        end
        else if (enter) begin
            case (SW[3:2])
                2'b00:   color[SW[1:0]][7:0]   <= SW[11:4];     // B
                2'b01:   color[SW[1:0]][15:8]  <= SW[11:4];     // G
                2'b10:   color[SW[1:0]][23:16] <= SW[11:4];     // R
                default: ;                                      // 不寫入
            endcase
        end
    end

    // VGA 顏色控制：{右半邊, 下半邊} 剛好就是區域代號
    wire [1:0] area = {X >= 320, Y >= 240};
    always @(posedge clk25M) begin
        if (!rst) {VGA_R, VGA_G, VGA_B} <= 24'h000000;
        else      {VGA_R, VGA_G, VGA_B} <= color[area];
    end
endmodule

// ----------------------------------------------------------------------------
// 按鍵除彈跳 + 按下脈波：KEY 按下為 0；穩定 LIMIT 個 clock 後 pressed 只亮一個 clock
// ----------------------------------------------------------------------------
module key_press #(parameter LIMIT = 500_000)(   // 500,000 / 50MHz = 10ms
    input      clk,
    input      rst,
    input      key,
    output reg pressed
);
    reg        s0, s1;        // 兩級同步，避免非同步按鍵造成 metastability
    reg        key_clk;       // 除彈跳後的穩定值
    reg [19:0] counter;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            s0      <= 1'b1;
            s1      <= 1'b1;
            key_clk <= 1'b1;
            counter <= 0;
            pressed <= 1'b0;
        end
        else begin
            s0      <= key;
            s1      <= s0;
            pressed <= 1'b0;
            if (key_clk ^ s1) begin
                if (counter >= LIMIT) begin
                    key_clk <= s1;
                    counter <= 0;
                    pressed <= ~s1;       // 1 -> 0 才算「按下」
                end
                else
                    counter <= counter + 1'b1;
            end
            else
                counter <= 0;
        end
    end
endmodule
