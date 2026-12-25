// ============================================================================
// 題目來源: Lab4-1 除彈跳電路 (Debounce Circuit) - DE2-115
// ============================================================================
// 【題目對照 - 規格與引腳分配 (投影片 p.4, p.5, p.6)】:
// ● 輸入/輸出:
//   - Input : clock (1 bit) 、KEY0 (reset) (1 bit) 、KEY3 (1 bit)
//   - Output: LEDR (18 bits) 、HEX0 (7 bits)
// ● 對應Pin:
//   - 使用 CLOCK_50 做為循序電路的時脈訊號輸入 clock (PIN_Y2)。
//   - 使用 KEY0 (reset) 進行非同步重置 (PIN_M23)。
//   - 使用 KEY3 做為按鍵輸入 (PIN_R24)。
//   - 使用 LEDR[17:0] 顯示跑馬燈/位移燈號 (PIN_H15 ~ PIN_G19)。
//   - 使用 HEX0[6:0] 顯示累加計數 (0~F) (PIN_H22 ~ PIN_G18)。
//
// 【題目對照 - 功能行為規格 (投影片 p.6)】:
// ■ 1. KEY0 按下時，做 reset 動作。Reset 時，LEDR 只亮最右邊第一顆 (LEDR[0]=1)，七段顯示 0。
// ■ 2. 每當按一次 KEY3，請將 LEDR 往左位移一位且七段從 0 累加到 15(F)。
// ■ 3. 當 LEDR[17]==1 時且按下 KEY3 時，回到 LEDR[0]==1。
// ■ 4. 七段顯示 F 時且按下 KEY3 時，七段顯示 0。
// ============================================================================

module lab4_1 #(
    parameter DEBOUNCE_LIMIT = 1000 // 濾波計數門檻 (預設 1000，符合投影片 p.4 規範)
)(
    input             clock,  // CLOCK_50 (50MHz)
    input             reset,  // KEY0 非同步重置 (Active-Low)
    input             key3,   // KEY3 按鍵輸入 (Active-Low)
    output reg [17:0] ledr,   // LEDR[17:0] 輸出 (Active-High)
    output     [6:0]  hex0    // HEX0[6:0] 七段顯示器輸出 (Active-Low)
);

    // ------------------------------------------------------------------------
    // 【題目對照 p.4】: 除彈跳模組實例化
    // ------------------------------------------------------------------------
    wire key3_deb;

    deb_KEYy #(
        .DEBOUNCE_LIMIT(DEBOUNCE_LIMIT)
    ) u_deb_key3 (
        .clk(clock),
        .reset(reset),
        .KEY(key3),
        .KEY_clk(key3_deb)
    );

    // ------------------------------------------------------------------------
    // 按鍵邊緣偵測 (Edge Detection)
    // KEY3 平時為 1，按下為 0。偵測負緣表示完成一次有效按下事件。
    // ------------------------------------------------------------------------
    reg key3_deb_dly;

    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            key3_deb_dly <= 1'b1;
        end else begin
            key3_deb_dly <= key3_deb;
        end
    end

    wire key3_pressed = (key3_deb_dly == 1'b1 && key3_deb == 1'b0);

    // ------------------------------------------------------------------------
    // 【題目對照 p.6】: LEDR 左移與七段計數器
    // - KEY0 按下時 (reset=0): LEDR 只亮最右邊第一顆 (18'b...0001)，七段顯示 0
    // - 每按一次 KEY3: LEDR 往左位移一位，LEDR[17]=1 時再按回到 LEDR[0]=1
    // - 每按一次 KEY3: 七段顯示從 0 累加到 15(F)，顯示 F 時再按回到 0
    // ------------------------------------------------------------------------
    reg [3:0] count;

    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            ledr  <= 18'b00_0000_0000_0000_0001; // 只亮最右邊第一顆 LEDR[0]
            count <= 4'd0;                       // 七段計數歸零
        end else if (key3_pressed) begin
            // 循環左移: 若 LEDR[17]==1，左移後自然回到 LEDR[0]==1
            ledr  <= (ledr == 18'd0) ? 18'b00_0000_0000_0000_0001 : {ledr[16:0], ledr[17]};
            // 4 位元計數器自然從 0 累加到 15 (F)，15 溢位後回到 0
            count <= count + 4'd1;
        end
    end

    // ------------------------------------------------------------------------
    // 七段顯示器解碼器
    // ------------------------------------------------------------------------
    SevenDisplay u_SevenDisplay (
        .count(count),
        .out(hex0)
    );

endmodule

// ============================================================================
// 【題目對照 p.4】: 除彈跳電路模組 (deb_KEYy)
// 規格說明:
// 1. KEY_clk 初始為 1。當按下 KEY (0) 時，KEY_clk ^ KEY 為 1，KEY_counter 開始累加。
// 2. 當 KEY 在 0 與 1 之間彈跳時，若跳回原狀態則 KEY_counter 歸零。
// 3. 連續維持相同狀態達 DEBOUNCE_LIMIT (預設 1000 次時脈) 後，方更新 KEY_clk。
// ============================================================================
module deb_KEYy #(
    parameter DEBOUNCE_LIMIT = 1000
)(
    input            clk,
    input            reset,
    input            KEY,
    output reg       KEY_clk
);

    reg [31:0] KEY_counter;

    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            KEY_counter <= 32'd0;
            KEY_clk     <= 1'b1;
        end else begin
            if (KEY_counter >= DEBOUNCE_LIMIT) begin
                KEY_clk     <= KEY;
                KEY_counter <= 32'd0;
            end else if (KEY_clk ^ KEY) begin
                KEY_counter <= KEY_counter + 32'd1;
            end else begin
                KEY_counter <= 32'd0;
            end
        end
    end

endmodule

// ============================================================================
// 七段顯示器解碼模組 (共陽極 Active-Low，0 點亮，1 熄滅)
// 輸入: 4-bit 數值 count (0 ~ 15)
// 輸出: 7-bit out (out[0]=a, out[1]=b, ..., out[6]=g)
// ============================================================================
module SevenDisplay (
    input      [3:0] count,
    output reg [6:0] out
);

    always @(*) begin
        case (count)
            4'h0: out = 7'b100_0000; // 0
            4'h1: out = 7'b111_1001; // 1
            4'h2: out = 7'b010_0100; // 2
            4'h3: out = 7'b011_0000; // 3
            4'h4: out = 7'b001_1001; // 4
            4'h5: out = 7'b001_0010; // 5
            4'h6: out = 7'b000_0010; // 6
            4'h7: out = 7'b111_1000; // 7
            4'h8: out = 7'b000_0000; // 8
            4'h9: out = 7'b001_0000; // 9
            4'hA: out = 7'b000_1000; // A (10)
            4'hB: out = 7'b000_0011; // b (11)
            4'hC: out = 7'b100_0110; // C (12)
            4'hD: out = 7'b010_0001; // d (13)
            4'hE: out = 7'b000_0110; // E (14)
            4'hF: out = 7'b000_1110; // F (15)
            default: out = 7'b111_1111;
        endcase
    end

endmodule
