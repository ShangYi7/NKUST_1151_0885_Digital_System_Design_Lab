// Lab5-1 學號左旋
// KEY0:reset  SW[1]:1 停止 / 0 左移  SW[0]:速度 (0 慢 1Hz、1 快 3Hz)
//
// TODO: 把下面兩個學號改成自己組員的學號（要剛好 10 個字元，不足補空白）
module lab5_1 #(
    parameter [79:0] STUDENT_ID1 = "C000000001",
    parameter [79:0] STUDENT_ID2 = "C000000002",
    parameter SLOW_CNT = 50_000_000,    // 1 Hz
    parameter FAST_CNT = 16_666_667     // 3 Hz；LCD 整面重寫約需 0.25 秒，再快會看不清楚
)(
    input        clk,
    input        rst,
    input  [1:0] SW,
    inout  [7:0] LCD_DATA,
    output       LCD_EN, LCD_RW, LCD_RS
);
    // ---------------- LCD 顯示 (老師提供的模組) ----------------
    reg [127:0] lcd_line1, lcd_line2;
    LCD u_LCD(.clock(clk), .reset(rst),
              .LCD_DATA(LCD_DATA), .LCD_EN(LCD_EN), .LCD_RW(LCD_RW), .LCD_RS(LCD_RS),
              .lcd_line1(lcd_line1), .lcd_line2(lcd_line2));

    wire [25:0] limit = SW[0] ? FAST_CNT - 1 : SLOW_CNT - 1;
    reg  [25:0] cnt;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            cnt       <= 0;
            lcd_line1 <= {STUDENT_ID1, {6{" "}}};
            lcd_line2 <= {STUDENT_ID2, {6{" "}}};
        end
        else if (!SW[1]) begin
            if (cnt >= limit) begin
                cnt <= 0;
                // 一個字元 8 bits，最左邊的字元搬到最右邊就是循環左移
                lcd_line1 <= {lcd_line1[119:0], lcd_line1[127:120]};
                lcd_line2 <= {lcd_line2[119:0], lcd_line2[127:120]};
            end
            else
                cnt <= cnt + 1'b1;
        end
    end
endmodule
