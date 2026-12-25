// ============================================================================
// 模組名稱: lab3_2
// 設計說明: 10 進制計算機 (Decimal Calculator)
// 實作目標: DE2-115 FPGA 開發板
// 程式風格:
//   - 使用最基礎的 Verilog 語法 (僅使用 reg、always @(*)、case 與 if-else)
//   - 不使用 function、不使用 localparam、不使用 wire 與 assign
//   - 邏輯平鋪直敘，容易閱讀與維護
// ============================================================================

module lab3_2 (
    input      [17:0] SW,   // 滑動開關輸入: A[17:10], B[9:2], Mode[1:0]
    output reg [6:0]  HEX0, // 答案個位數
    output reg [6:0]  HEX1, // 答案十位數
    output reg [6:0]  HEX2, // 答案百位數
    output reg [6:0]  HEX3, // 答案千位數 / 負號
    output reg [6:0]  HEX4, // 輸入 B 個位數
    output reg [6:0]  HEX5, // 輸入 B 十位數
    output reg [6:0]  HEX6, // 輸入 A 個位數
    output reg [6:0]  HEX7  // 輸入 A 十位數
);

    // 內部變數宣告
    reg [3:0]  a_tens, a_ones, b_tens, b_ones;
    reg [1:0]  mode;
    reg        is_nan;
    reg [6:0]  a_val, b_val;
    reg [13:0] res;
    reg        is_neg;
    reg        is_undf;
    reg [13:0] div_1000, div_100, div_10, div_1;
    reg [3:0]  ans_thousands, ans_hundreds, ans_tens, ans_ones;

    // 核心組合邏輯
    always @(*) begin
        // 1. 讀取開關訊號
        a_tens = SW[17:14];
        a_ones = SW[13:10];
        b_tens = SW[9:6];
        b_ones = SW[5:2];
        mode   = SW[1:0];

        // 2. 判斷是否有開關數值大於 9 (非法十進制數字)
        if (a_tens > 4'd9 || a_ones > 4'd9 || b_tens > 4'd9 || b_ones > 4'd9) begin
            is_nan = 1'b1;
        end else begin
            is_nan = 1'b0;
        end

        // 3. 將十位與個位組合成數值
        a_val = (a_tens * 4'd10) + a_ones;
        b_val = (b_tens * 4'd10) + b_ones;

        // 4. 四則運算
        res     = 14'd0;
        is_neg  = 1'b0;
        is_undf = 1'b0;

        case (mode)
            2'b00: begin // 加法: A + B
                res = a_val + b_val;
            end

            2'b01: begin // 減法: A - B
                if (a_val >= b_val) begin
                    res    = a_val - b_val;
                    is_neg = 1'b0;
                end else begin
                    res    = b_val - a_val;
                    is_neg = 1'b1; // 記錄為負數
                end
            end

            2'b10: begin // 乘法: A * B
                res = a_val * b_val;
            end

            2'b11: begin // 除法: A / B
                if (b_val == 7'd0) begin
                    is_undf = 1'b1; // 除以 0 為未定義
                    res     = 14'd0;
                end else begin
                    res     = a_val / b_val;
                end
            end
        endcase

        // 5. 將運算結果拆解為千、百、十、個位數
        div_1000 = (res / 14'd1000) % 14'd10;
        div_100  = (res / 14'd100)  % 14'd10;
        div_10   = (res / 14'd10)   % 14'd10;
        div_1    = res % 14'd10;

        ans_thousands = div_1000[3:0];
        ans_hundreds  = div_100[3:0];
        ans_tens      = div_10[3:0];
        ans_ones      = div_1[3:0];

        // 6. 輸入 A、B 的七段顯示解碼 (HEX7 ~ HEX4)
        case (a_tens)
            4'h0: HEX7 = 7'b100_0000;
            4'h1: HEX7 = 7'b111_1001;
            4'h2: HEX7 = 7'b010_0100;
            4'h3: HEX7 = 7'b011_0000;
            4'h4: HEX7 = 7'b001_1001;
            4'h5: HEX7 = 7'b001_0010;
            4'h6: HEX7 = 7'b000_0010;
            4'h7: HEX7 = 7'b111_1000;
            4'h8: HEX7 = 7'b000_0000;
            4'h9: HEX7 = 7'b001_0000;
            4'hA: HEX7 = 7'b000_1000;
            4'hB: HEX7 = 7'b000_0011;
            4'hC: HEX7 = 7'b100_0110;
            4'hD: HEX7 = 7'b010_0001;
            4'hE: HEX7 = 7'b000_0110;
            4'hF: HEX7 = 7'b000_1110;
            default: HEX7 = 7'b111_1111;
        endcase

        case (a_ones)
            4'h0: HEX6 = 7'b100_0000;
            4'h1: HEX6 = 7'b111_1001;
            4'h2: HEX6 = 7'b010_0100;
            4'h3: HEX6 = 7'b011_0000;
            4'h4: HEX6 = 7'b001_1001;
            4'h5: HEX6 = 7'b001_0010;
            4'h6: HEX6 = 7'b000_0010;
            4'h7: HEX6 = 7'b111_1000;
            4'h8: HEX6 = 7'b000_0000;
            4'h9: HEX6 = 7'b001_0000;
            4'hA: HEX6 = 7'b000_1000;
            4'hB: HEX6 = 7'b000_0011;
            4'hC: HEX6 = 7'b100_0110;
            4'hD: HEX6 = 7'b010_0001;
            4'hE: HEX6 = 7'b000_0110;
            4'hF: HEX6 = 7'b000_1110;
            default: HEX6 = 7'b111_1111;
        endcase

        case (b_tens)
            4'h0: HEX5 = 7'b100_0000;
            4'h1: HEX5 = 7'b111_1001;
            4'h2: HEX5 = 7'b010_0100;
            4'h3: HEX5 = 7'b011_0000;
            4'h4: HEX5 = 7'b001_1001;
            4'h5: HEX5 = 7'b001_0010;
            4'h6: HEX5 = 7'b000_0010;
            4'h7: HEX5 = 7'b111_1000;
            4'h8: HEX5 = 7'b000_0000;
            4'h9: HEX5 = 7'b001_0000;
            4'hA: HEX5 = 7'b000_1000;
            4'hB: HEX5 = 7'b000_0011;
            4'hC: HEX5 = 7'b100_0110;
            4'hD: HEX5 = 7'b010_0001;
            4'hE: HEX5 = 7'b000_0110;
            4'hF: HEX5 = 7'b000_1110;
            default: HEX5 = 7'b111_1111;
        endcase

        case (b_ones)
            4'h0: HEX4 = 7'b100_0000;
            4'h1: HEX4 = 7'b111_1001;
            4'h2: HEX4 = 7'b010_0100;
            4'h3: HEX4 = 7'b011_0000;
            4'h4: HEX4 = 7'b001_1001;
            4'h5: HEX4 = 7'b001_0010;
            4'h6: HEX4 = 7'b000_0010;
            4'h7: HEX4 = 7'b111_1000;
            4'h8: HEX4 = 7'b000_0000;
            4'h9: HEX4 = 7'b001_0000;
            4'hA: HEX4 = 7'b000_1000;
            4'hB: HEX4 = 7'b000_0011;
            4'hC: HEX4 = 7'b100_0110;
            4'hD: HEX4 = 7'b010_0001;
            4'hE: HEX4 = 7'b000_0110;
            4'hF: HEX4 = 7'b000_1110;
            default: HEX4 = 7'b111_1111;
        endcase

        // 7. 答案輸出解碼 (HEX3 ~ HEX0)
        if (is_nan) begin
            // 異常情況 1: 非 0~9 數值，顯示 " NAN"
            HEX3 = 7'b111_1111; // 全滅
            HEX2 = 7'b010_1011; // n
            HEX1 = 7'b000_1000; // A
            HEX0 = 7'b010_1011; // n
        end else if (is_undf) begin
            // 異常情況 2: 除數為 0，顯示 "UNdF"
            HEX3 = 7'b100_0001; // U
            HEX2 = 7'b010_1011; // n
            HEX1 = 7'b010_0001; // d
            HEX0 = 7'b000_1110; // F
        end else if (is_neg) begin
            // 特殊情況 3: 減法負數，顯示 "-0XX"
            HEX3 = 7'b011_1111; // 負號 '-'
            HEX2 = 7'b100_0000; // 百位固定為 0

            case (ans_tens)
                4'd0: HEX1 = 7'b100_0000;
                4'd1: HEX1 = 7'b111_1001;
                4'd2: HEX1 = 7'b010_0100;
                4'd3: HEX1 = 7'b011_0000;
                4'd4: HEX1 = 7'b001_1001;
                4'd5: HEX1 = 7'b001_0010;
                4'd6: HEX1 = 7'b000_0010;
                4'd7: HEX1 = 7'b111_1000;
                4'd8: HEX1 = 7'b000_0000;
                4'd9: HEX1 = 7'b001_0000;
                default: HEX1 = 7'b111_1111;
            endcase

            case (ans_ones)
                4'd0: HEX0 = 7'b100_0000;
                4'd1: HEX0 = 7'b111_1001;
                4'd2: HEX0 = 7'b010_0100;
                4'd3: HEX0 = 7'b011_0000;
                4'd4: HEX0 = 7'b001_1001;
                4'd5: HEX0 = 7'b001_0010;
                4'd6: HEX0 = 7'b000_0010;
                4'd7: HEX0 = 7'b111_1000;
                4'd8: HEX0 = 7'b000_0000;
                4'd9: HEX0 = 7'b001_0000;
                default: HEX0 = 7'b111_1111;
            endcase
        end else begin
            // 正常情況 4: 顯示 4 位十進制補零數值
            case (ans_thousands)
                4'd0: HEX3 = 7'b100_0000;
                4'd1: HEX3 = 7'b111_1001;
                4'd2: HEX3 = 7'b010_0100;
                4'd3: HEX3 = 7'b011_0000;
                4'd4: HEX3 = 7'b001_1001;
                4'd5: HEX3 = 7'b001_0010;
                4'd6: HEX3 = 7'b000_0010;
                4'd7: HEX3 = 7'b111_1000;
                4'd8: HEX3 = 7'b000_0000;
                4'd9: HEX3 = 7'b001_0000;
                default: HEX3 = 7'b111_1111;
            endcase

            case (ans_hundreds)
                4'd0: HEX2 = 7'b100_0000;
                4'd1: HEX2 = 7'b111_1001;
                4'd2: HEX2 = 7'b010_0100;
                4'd3: HEX2 = 7'b011_0000;
                4'd4: HEX2 = 7'b001_1001;
                4'd5: HEX2 = 7'b001_0010;
                4'd6: HEX2 = 7'b000_0010;
                4'd7: HEX2 = 7'b111_1000;
                4'd8: HEX2 = 7'b000_0000;
                4'd9: HEX2 = 7'b001_0000;
                default: HEX2 = 7'b111_1111;
            endcase

            case (ans_tens)
                4'd0: HEX1 = 7'b100_0000;
                4'd1: HEX1 = 7'b111_1001;
                4'd2: HEX1 = 7'b010_0100;
                4'd3: HEX1 = 7'b011_0000;
                4'd4: HEX1 = 7'b001_1001;
                4'd5: HEX1 = 7'b001_0010;
                4'd6: HEX1 = 7'b000_0010;
                4'd7: HEX1 = 7'b111_1000;
                4'd8: HEX1 = 7'b000_0000;
                4'd9: HEX1 = 7'b001_0000;
                default: HEX1 = 7'b111_1111;
            endcase

            case (ans_ones)
                4'd0: HEX0 = 7'b100_0000;
                4'd1: HEX0 = 7'b111_1001;
                4'd2: HEX0 = 7'b010_0100;
                4'd3: HEX0 = 7'b011_0000;
                4'd4: HEX0 = 7'b001_1001;
                4'd5: HEX0 = 7'b001_0010;
                4'd6: HEX0 = 7'b000_0010;
                4'd7: HEX0 = 7'b111_1000;
                4'd8: HEX0 = 7'b000_0000;
                4'd9: HEX0 = 7'b001_0000;
                default: HEX0 = 7'b111_1111;
            endcase
        end
    end

endmodule
