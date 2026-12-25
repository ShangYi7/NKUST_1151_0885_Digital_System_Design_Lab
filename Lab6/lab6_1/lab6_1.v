// Lab6-1 運算式合法性檢測
// IR：A B C -> 變數；1( 2) 3* 4[ 5] 6+ 7{ 8}；0x16 顯示結果；0x17 清除
// 最多 16 個字元，超過從第一個字元開始覆蓋
module lab6_1(
    input             clk,
    input             rst,
    input             IRDA_RXD,
    output reg [17:0] LEDR,
    inout      [7:0]  LCD_DATA,
    output            LCD_EN, LCD_RW, LCD_RS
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

    localparam KEY_SHOW = 8'h16, KEY_CLEAR = 8'h17;

    // IR key code -> ASCII
    reg       valid;
    reg [7:0] ascii;
    always @(*) begin
        valid = 1'b1;
        case (key_code)
            8'h0F:   ascii = "A";
            8'h13:   ascii = "B";
            8'h10:   ascii = "C";
            8'h01:   ascii = "(";
            8'h02:   ascii = ")";
            8'h03:   ascii = "*";
            8'h04:   ascii = "[";
            8'h05:   ascii = "]";
            8'h06:   ascii = "+";
            8'h07:   ascii = "{";
            8'h08:   ascii = "}";
            default: begin ascii = " "; valid = 1'b0; end
        endcase
    end

    localparam INPUT = 2'd0,    // 輸入運算式
               CHECK = 2'd1,    // 每個 clock 檢查一個字元
               JUDGE = 2'd2,    // 最後判定
               SHOW  = 2'd3;    // 第二列顯示結果
    localparam R_ERROR = 2'd0, R_TRUE = 2'd1, R_FALSE = 2'd2;

    reg [1:0]   state, result;
    reg [127:0] text;           // 第一列 16 個字元，[127:120] 是最左邊
    reg [3:0]   pos;            // 下一個要寫入的位置
    reg [4:0]   len;            // 已輸入長度 0~16
    reg [4:0]   idx;            // 正在檢查第幾個字元

    reg [1:0]   stack [0:15];   // 括號堆疊：0 ( 、1 [ 、2 {
    reg [4:0]   sp;             // 堆疊深度
    reg         need_operand;   // 1: 現在該接變數或左括號；0: 該接運算子或右括號
    reg         bad;
    reg [3:0]   n0, n1, n2;     // 三種括號各幾組

    wire [7:0] ch = text[(15 - idx[3:0]) * 8 +: 8];
    wire [3:0] top = sp[3:0] - 4'd1;

    // 分類目前字元
    reg       is_open, is_close, is_op;
    reg [1:0] kind;
    always @(*) begin
        is_open  = (ch == "(") || (ch == "[") || (ch == "{");
        is_close = (ch == ")") || (ch == "]") || (ch == "}");
        is_op    = (ch == "+") || (ch == "*");
        case (ch)
            "[", "]": kind = 2'd1;
            "{", "}": kind = 2'd2;
            default:  kind = 2'd0;
        endcase
    end

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            state <= INPUT;
            result <= R_ERROR;
            text  <= {16{" "}};
            pos   <= 0;
            len   <= 0;
            idx   <= 0;
            sp    <= 0;
            need_operand <= 1'b1;
            bad   <= 1'b0;
            {n0, n1, n2} <= 12'd0;
        end
        else begin
            case (state)
                INPUT, SHOW: begin
                    if (ir_press && key_code == KEY_CLEAR) begin
                        state <= INPUT;
                        text  <= {16{" "}};
                        pos   <= 0;
                        len   <= 0;
                    end
                    else if (ir_press && key_code == KEY_SHOW) begin
                        idx <= 0;
                        sp  <= 0;
                        bad <= 1'b0;
                        need_operand <= 1'b1;
                        {n0, n1, n2} <= 12'd0;
                        if (len == 0) begin
                            result <= R_ERROR;
                            state  <= SHOW;
                        end
                        else
                            state  <= CHECK;
                    end
                    else if (ir_press && valid) begin
                        state <= INPUT;             // 再輸入時第二列與 LEDR 會熄掉
                        text[(15 - pos) * 8 +: 8] <= ascii;
                        pos   <= pos + 1'b1;        // 4 bits，自然從 15 回到 0
                        if (len < 16) len <= len + 1'b1;
                    end
                end

                CHECK: begin
                    if (is_open) begin
                        if (!need_operand) bad <= 1'b1;
                        stack[sp[3:0]] <= kind;
                        sp <= sp + 1'b1;
                    end
                    else if (is_close) begin
                        // 右括號必須和最後一個左括號同類
                        if (need_operand || sp == 0 || stack[top] != kind)
                            bad <= 1'b1;
                        else begin
                            sp <= sp - 1'b1;
                            case (kind)
                                2'd0:    n0 <= n0 + 1'b1;
                                2'd1:    n1 <= n1 + 1'b1;
                                default: n2 <= n2 + 1'b1;
                            endcase
                        end
                    end
                    else if (is_op) begin
                        if (need_operand) bad <= 1'b1;
                        need_operand <= 1'b1;
                    end
                    else begin                      // 變數 A~C
                        if (!need_operand) bad <= 1'b1;
                        need_operand <= 1'b0;
                    end

                    idx <= idx + 1'b1;
                    if (idx == len - 1'b1) state <= JUDGE;
                end

                JUDGE: begin
                    // 結束時括號要全部配對完，而且不能停在「還缺運算元」
                    result <= (!bad && sp == 0 && !need_operand) ? R_TRUE : R_FALSE;
                    state  <= SHOW;
                end
            endcase
        end
    end

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            LEDR      <= 18'd0;
            lcd_line1 <= {16{" "}};
            lcd_line2 <= {16{" "}};
        end
        else begin
            LEDR      <= (state == SHOW && result == R_TRUE) ? 18'h3FFFF : 18'd0;
            lcd_line1 <= text;
            if (state != SHOW)
                lcd_line2 <= {16{" "}};
            else case (result)
                R_TRUE:  lcd_line2 <= {"true():", 4'h3, n0, "[]:", 4'h3, n1, "{}:", 4'h3, n2};
                R_FALSE: lcd_line2 <= {"false", {11{" "}}};
                default: lcd_line2 <= {"error", {11{" "}}};
            endcase
        end
    end
endmodule
