// Lab4-3 節奏遊戲
// KEY0:reset  KEY3:打擊  SW[1:0]:LED 左旋頻率
// LEDR15 按下 +10；LEDR17、16、14、13 按下 +5；其他位置 -5；分數限制在 0~1000
module lab4_3 #(
    parameter CLK_HZ  = 50_000_000,
    parameter DEB_CNT = 500_000
)(
    input             clock,
    input             reset,
    input             key3,
    input      [1:0]  sw,
    output reg [17:0] ledr,
    output     [6:0]  hex3, hex2, hex1, hex0
);
    wire hit;
    key_press #(.LIMIT(DEB_CNT)) u_key3(.clk(clock), .rst(reset), .key(key3), .pressed(hit));

    // 四種頻率：每秒移動 2、4、8、16 格
    reg [25:0] limit;
    always @(*) begin
        case (sw)
            2'b00:   limit = CLK_HZ / 2  - 1;
            2'b01:   limit = CLK_HZ / 4  - 1;
            2'b10:   limit = CLK_HZ / 8  - 1;
            default: limit = CLK_HZ / 16 - 1;
        endcase
    end

    // 用 >= 比較：從慢切到快時計數器可能已超過新上限，用 == 會卡很久
    reg [25:0] cnt;
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            cnt  <= 0;
            ledr <= 18'd1;
        end
        else if (cnt >= limit) begin
            cnt  <= 0;
            ledr <= {ledr[16:0], ledr[17]};
        end
        else
            cnt <= cnt + 1'b1;
    end

    reg [9:0] score;
    always @(posedge clock or negedge reset) begin
        if (!reset)
            score <= 0;
        else if (hit) begin
            if (ledr[15])
                score <= (score >= 10'd990) ? 10'd1000 : score + 10'd10;
            else if (ledr[17] | ledr[16] | ledr[14] | ledr[13])
                score <= (score >= 10'd995) ? 10'd1000 : score + 10'd5;
            else
                score <= (score <= 10'd5) ? 10'd0 : score - 10'd5;
        end
    end

    wire [3:0] n3 = score / 1000;
    wire [3:0] n2 = (score / 100) % 10;
    wire [3:0] n1 = (score / 10) % 10;
    wire [3:0] n0 = score % 10;
    SevenDisplay u3(.count(n3), .out(hex3));
    SevenDisplay u2(.count(n2), .out(hex2));
    SevenDisplay u1(.count(n1), .out(hex1));
    SevenDisplay u0(.count(n0), .out(hex0));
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

// 七段顯示器解碼 (0 亮、1 暗，out[0]=a ... out[6]=g)
module SevenDisplay(
    input      [3:0] count,
    output reg [6:0] out
);
    always @(*) begin
        case (count)
            4'h0: out = 7'b100_0000;
            4'h1: out = 7'b111_1001;
            4'h2: out = 7'b010_0100;
            4'h3: out = 7'b011_0000;
            4'h4: out = 7'b001_1001;
            4'h5: out = 7'b001_0010;
            4'h6: out = 7'b000_0010;
            4'h7: out = 7'b111_1000;
            4'h8: out = 7'b000_0000;
            4'h9: out = 7'b001_0000;
            4'hA: out = 7'b000_1000;
            4'hB: out = 7'b000_0011;
            4'hC: out = 7'b100_0110;
            4'hD: out = 7'b010_0001;
            4'hE: out = 7'b000_0110;
            default: out = 7'b000_1110;
        endcase
    end
endmodule
