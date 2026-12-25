// Lab5-2 凱薩密碼
// IR 輸入 0~9、A~C (最多 10 個，超過從第一個開始覆蓋)；KEY3 按下後第二排顯示加密結果
// 加密：(數值 + SW) mod 13，順序 0,1,...,9,A,B,C
module lab5_2 #(
    parameter DEB_CNT = 500_000,
    // 1: 加密後再輸入新數字就把第二排清掉 (投影片文字：輸入期間第二排不顯示)
    // 0: 保留上一次的加密結果 (投影片第 20 頁照片的樣子)
    parameter CLEAR_ON_INPUT = 1
)(
    input        clk,
    input        rst,
    input        IRDA_RXD,
    input        Button,        // KEY3
    input  [3:0] SW,
    inout  [7:0] LCD_DATA,
    output       LCD_EN, LCD_RW, LCD_RS
);
    // ---------------- IR 接收 (老師提供的模組) ----------------
    wire        IR_READY;
    wire [31:0] IR_DATA;
    IR_RECEIVE IR(.iCLK(clk), .iRST_n(rst), .iIRDA(IRDA_RXD),
                  .oDATA_READY(IR_READY), .oDATA(IR_DATA));

    // IR_READY 的負緣 = 一筆新按鍵；轉成一個 clock 的脈波，讓整個設計只用一個時脈
    reg  ready_d;
    wire ir_press = ready_d & ~IR_READY;
    wire [7:0] key_code = IR_DATA[23:16];
    always @(posedge clk or negedge rst) begin
        if (!rst) ready_d <= 1'b0;
        else      ready_d <= IR_READY;
    end

    // ---------------- LCD 顯示 (老師提供的模組) ----------------
    reg [127:0] lcd_line1, lcd_line2;
    LCD u_LCD(.clock(clk), .reset(rst),
              .LCD_DATA(LCD_DATA), .LCD_EN(LCD_EN), .LCD_RW(LCD_RW), .LCD_RS(LCD_RS),
              .lcd_line1(lcd_line1), .lcd_line2(lcd_line2));

    wire encrypt;
    key_press #(.LIMIT(DEB_CNT)) u_key(.clk(clk), .rst(rst), .key(Button), .pressed(encrypt));

    // IR key code -> 數值 0~12
    reg       valid;
    reg [3:0] value;
    always @(*) begin
        valid = 1'b1;
        value = 4'd0;
        case (key_code)
            8'h00, 8'h01, 8'h02, 8'h03, 8'h04,
            8'h05, 8'h06, 8'h07, 8'h08, 8'h09: value = key_code[3:0];
            8'h0F:   value = 4'd10;     // A
            8'h13:   value = 4'd11;     // B
            8'h10:   value = 4'd12;     // C
            default: valid = 1'b0;      // 其他按鍵不理會
        endcase
    end

    // 數值 -> LCD 的 ASCII
    function [7:0] to_ascii;
        input [3:0] v;
        to_ascii = (v < 10) ? 8'h30 + v : 8'h41 + (v - 4'd10);
    endfunction

    // 加密；最大 12 + 15 = 27，所以要 5 bits 才不會溢位
    function [3:0] caesar;
        input [3:0] v, shift;
        reg   [4:0] sum;
        begin
            sum    = v + shift;
            caesar = sum % 5'd13;
        end
    endfunction

    reg [3:0] num [0:9];        // 原始數字
    reg [3:0] enc [0:9];        // 加密後的數字
    reg [3:0] pos;              // 下一個要寫入的位置 0~9
    reg [3:0] len;              // 已輸入幾個，最多 10
    reg [3:0] enc_len;          // 第二排要顯示幾個，0 = 不顯示
    integer   i;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            pos     <= 0;
            len     <= 0;
            enc_len <= 0;
            for (i = 0; i < 10; i = i + 1) begin
                num[i] <= 0;
                enc[i] <= 0;
            end
        end
        else if (ir_press && valid) begin
            num[pos] <= value;
            pos      <= (pos == 9) ? 4'd0 : pos + 1'b1;
            if (len < 10)
                len  <= len + 1'b1;
            if (CLEAR_ON_INPUT)
                enc_len <= 0;
        end
        else if (encrypt) begin
            for (i = 0; i < 10; i = i + 1)
                enc[i] <= caesar(num[i], SW);
            enc_len <= len;
        end
    end

    // 左三格與右三格固定空白，中間 10 格放數字
    integer j;
    always @(posedge clk) begin
        lcd_line1 <= {16{" "}};
        lcd_line2 <= {16{" "}};
        for (j = 0; j < 10; j = j + 1) begin
            if (j < len)     lcd_line1[(12 - j) * 8 +: 8] <= to_ascii(num[j]);
            if (j < enc_len) lcd_line2[(12 - j) * 8 +: 8] <= to_ascii(enc[j]);
        end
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
