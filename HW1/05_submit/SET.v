// HW1 指定集合：每個 clock 檢查一個點，64 個點數完就輸出個數
module SET (clk, rst, en, central, radius, mode, busy, valid, candidate);

input clk, rst, en;
input [23:0] central;
input [11:0] radius;
input [1:0] mode;
output reg busy, valid;
output reg [7:0] candidate;

reg [5:0] n;                    // 第幾個點，0~63
wire [3:0] X = n[2:0] + 1;      // 1~8
wire [3:0] Y = n[5:3] + 1;      // 1~8

// 點到圓心的差。相減變負數也沒關係，平方後的低 9 bits 仍然正確
wire [8:0] ax = X - central[23:20];
wire [8:0] ay = Y - central[19:16];
wire [8:0] bx = X - central[15:12];
wire [8:0] by = Y - central[11:8];
wire [8:0] ra = radius[11:8];
wire [8:0] rb = radius[7:4];

// 距離平方 <= 半徑平方，就是在圓內 (邊上也算)
wire in_A = (ax*ax + ay*ay <= ra*ra);
wire in_B = (bx*bx + by*by <= rb*rb);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        busy      <= 0;
        valid     <= 0;
        candidate <= 0;
        n         <= 0;
    end
    else if (valid) begin       // 答案已輸出一個 cycle，回到等待 (要比 busy 先檢查)
        valid <= 0;
        busy  <= 0;
    end
    else if (busy) begin        // 計算中
        case (mode)
            2'b00:   candidate <= candidate + in_A;
            2'b01:   candidate <= candidate + (in_A & in_B);
            default: candidate <= candidate + (in_A ^ in_B);
        endcase
        n <= n + 1;             // 數到 63 後會自己回到 0
        if (n == 63) valid <= 1;
    end
    else if (en) begin          // 收到新的一題
        busy      <= 1;
        candidate <= 0;
    end
end

endmodule
