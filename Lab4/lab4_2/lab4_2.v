// Lab4-2 反應力判斷遊戲
// KEY0:reset  KEY1:開始  KEY3:反應/下一輪
// IDLE -KEY1-> WAIT -亂數秒到-> REACT -KEY3 或滿 20 秒-> SHOW -KEY3-> WAIT
//              WAIT -偷按 KEY3-> FOUL(NONE) -KEY3-> WAIT
module lab4_2 #(
    parameter SEC_CNT  = 50_000_000,   // 1 秒
    parameter TICK_CNT = 500_000,      // 0.01 秒
    parameter DEB_CNT  = 500_000       // 除彈跳 10ms
)(
    input             clock,
    input             reset,
    input             key1,
    input             key3,
    output     [17:0] ledr,
    output reg [6:0]  hex3, hex2, hex1, hex0
);
    localparam IDLE = 3'd0, WAIT = 3'd1, REACT = 3'd2, SHOW = 3'd3, FOUL = 3'd4;

    reg [2:0]  state;
    reg [3:0]  lfsr;             // 1~15 的偽隨機亂數
    reg [3:0]  target;           // 這一輪要等幾秒
    reg [3:0]  sec;              // 已經等了幾秒
    reg [25:0] cnt;              // 秒 / 0.01 秒 共用計數器
    reg [3:0]  d3, d2, d1, d0;   // 10秒、1秒、0.1秒、0.01秒

    wire start, hit;
    key_press #(.LIMIT(DEB_CNT)) u_key1(.clk(clock), .rst(reset), .key(key1), .pressed(start));
    key_press #(.LIMIT(DEB_CNT)) u_key3(.clk(clock), .rst(reset), .key(key3), .pressed(hit));

    // LFSR 每個 clock 都在跑，人按下按鍵的瞬間才取值，所以每次都不同
    always @(posedge clock or negedge reset) begin
        if (!reset) lfsr <= 4'b0001;
        else        lfsr <= {lfsr[0] ^ lfsr[1], lfsr[3], lfsr[2], lfsr[1]};
    end

    // 進入 WAIT 的條件：第一次按 KEY1，或結束/偷跑後再按 KEY3
    wire new_round = (state == IDLE && start) ||
                     ((state == SHOW || state == FOUL) && hit);

    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            state  <= IDLE;
            target <= 4'd1;
            sec    <= 0;
            cnt    <= 0;
            {d3, d2, d1, d0} <= 16'd0;
        end
        else if (new_round) begin
            state  <= WAIT;
            target <= lfsr;
            sec    <= 0;
            cnt    <= 0;
            {d3, d2, d1, d0} <= 16'd0;
        end
        else begin
            case (state)
                WAIT: begin
                    if (hit)
                        state <= FOUL;
                    else if (sec == target) begin
                        state <= REACT;
                        cnt   <= 0;
                    end
                    else if (cnt >= SEC_CNT - 1) begin
                        cnt <= 0;
                        sec <= sec + 1'b1;
                    end
                    else
                        cnt <= cnt + 1'b1;
                end

                REACT: begin
                    if (hit || d3 == 4'd2)          // 按下，或已到 20.00 秒
                        state <= SHOW;
                    else if (cnt >= TICK_CNT - 1) begin
                        cnt <= 0;
                        // 四位數 BCD 進位
                        if (d0 != 9)      d0 <= d0 + 1'b1;
                        else begin
                            d0 <= 0;
                            if (d1 != 9)  d1 <= d1 + 1'b1;
                            else begin
                                d1 <= 0;
                                if (d2 != 9) d2 <= d2 + 1'b1;
                                else begin
                                    d2 <= 0;
                                    d3 <= d3 + 1'b1;
                                end
                            end
                        end
                    end
                    else
                        cnt <= cnt + 1'b1;
                end

                default: ;                          // IDLE、SHOW、FOUL 等按鍵
            endcase
        end
    end

    assign ledr = (state == REACT) ? 18'h3FFFF : 18'd0;

    wire [6:0] s3, s2, s1, s0;
    SevenDisplay u3(.count(d3), .out(s3));
    SevenDisplay u2(.count(d2), .out(s2));
    SevenDisplay u1(.count(d1), .out(s1));
    SevenDisplay u0(.count(d0), .out(s0));

    always @(*) begin
        if (state == FOUL) begin                    // 偷跑顯示 NONE
            hex3 = 7'b100_1000;   // N
            hex2 = 7'b100_0000;   // O
            hex1 = 7'b100_1000;   // N
            hex0 = 7'b000_0110;   // E
        end
        else begin
            hex3 = s3;  hex2 = s2;  hex1 = s1;  hex0 = s0;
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
