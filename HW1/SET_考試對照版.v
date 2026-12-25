// 【P4】= PDF 第 4 頁看得到    【背】= PDF 沒有，要自己記
module SET (clk, rst, en, central, radius, mode, busy, valid, candidate); // 【P4】腳位名稱

input clk, rst, en;                  // 【P4】
input [23:0] central;                // 【P4】24 bits
input [11:0] radius;                 // 【P4】12 bits
input [1:0] mode;                    // 【P4】2 bits
output reg busy, valid;              // 【P4】 (reg 要背)
output reg [7:0] candidate;          // 【P4】8 bits (reg 要背)

reg [5:0] n;                         // 【背】數 0~63
wire [3:0] X = n[2:0] + 1;           // 【背】1~8
wire [3:0] Y = n[5:3] + 1;           // 【背】1~8

//   【背】wire [8:0] 名字 = X 或 Y 減圓心     【P4】哪幾個 bit
wire [8:0] ax = X - central[23:20];  // 【P4】x1
wire [8:0] ay = Y - central[19:16];  // 【P4】y1
wire [8:0] bx = X - central[15:12];  // 【P4】x2
wire [8:0] by = Y - central[11:8];   // 【P4】y2
wire [8:0] ra = radius[11:8];        // 【P4】r1
wire [8:0] rb = radius[7:4];         // 【P4】r2

wire in_A = (ax*ax + ay*ay <= ra*ra); // 【背】圓形公式；【P6】邊上也算，所以是 <=
wire in_B = (bx*bx + by*by <= rb*rb); // 【背】同一個公式換成 B

always @(posedge clk or posedge rst) begin   // 【背】；【P4】正緣、高位準非同步重置
    if (rst) begin                           // 【背】全部歸 0
        busy      <= 0;
        valid     <= 0;
        candidate <= 0;
        n         <= 0;
    end
    else if (valid) begin                    // 【P5】輸出後，下一個 cycle 都設為 0
        valid <= 0;
        busy  <= 0;
    end
    else if (busy) begin                     // 【背】計算中：一個 clock 數一格
        case (mode)                          // 【P4】三種 mode 的意思 (寫法要背)
            2'b00:   candidate <= candidate + in_A;             // A
            2'b01:   candidate <= candidate + (in_A & in_B);    // A 交集 B
            default: candidate <= candidate + (in_A ^ in_B);    // 聯集減交集 = 只在其中一個
        endcase
        n <= n + 1;                          // 【背】
        if (n == 63) valid <= 1;             // 【背】數完；【P5】輸出結果時 valid 設為 1
    end
    else if (en) begin                       // 【P5】en 為 1 時輸入資料
        busy      <= 1;                      // 【P5】運算中 busy 設為 1
        candidate <= 0;                      // 【背】重新計算
    end
end

endmodule
