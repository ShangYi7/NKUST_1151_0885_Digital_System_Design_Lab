// ============================================================================
// 題目來源: Lab3-3 紅綠燈系統 (Traffic Light System) - DE2-115
// ============================================================================
// 【題目對照 - 規格與引腳分配 (投影片 p.18)】:
// ● 輸入/輸出:
//   - Input : clock (1 bit)、reset (1 bit)
//   - Output: G (1 bit)、Y (1 bit)、R (1 bit)、out (7 bits)
// ● 對應Pin:
//   - 使用 CLOCK_50 做為循序電路的時脈訊號輸入 clock (PIN_Y2)。
//   - 使用 SW0 控制輸入 reset 的 1 bit (PIN_AB28)。
//   - 使用 LEDR0 顯示輸出 G 的 1 bit (PIN_G19)。
//   - 使用 LEDR1 顯示輸出 Y 的 1 bit (PIN_F19)。
//   - 使用 LEDR2 顯示輸出 R 的 1 bit (PIN_E19)。
//   - 使用 HEX06～HEX00 顯示輸出 out 的 7 bits (PIN_H22 ~ PIN_G18)。
//
// 【題目對照 - 系統架構與電路設計 (投影片 p.19, p.20, p.21)】:
// ■ 1. 燈號變化順序: 綠 -> 黃 -> 紅，依燈號倒數，並以七段顯示器顯示。
// ■ 2. 正緣同步電路，低位準非同步重置。
// ■ 3. reset=0 時，CurrentState 重置為綠燈，倒數數字重置為 15。
// ■ 4. reset=1 時，依 CurrentState 及倒數數字決定 NextState，並輸出燈號。
// ■ 5. FPGA clock 50 MHz 藉由除頻器 (計數器) 降為 1 Hz。
// ■ 6. state machine 條件判斷: 倒數到 0 時切換 state 變化燈號。
// ■ 7. structural description: 除頻器 (循序)、Controller (循序+組合)、七段顯示器 (組合)。
// ■ Traffic_light_controller:
//      - 組合邏輯 1: 依 current_state 與倒數數字計算 next_state
//      - 循序邏輯   : 時脈正緣更新 current_state，並用 count 計算倒數結果
//      - 組合邏輯 2: 依 current_state 輸出 G、Y、R 燈號
// ============================================================================

// ----------------------------------------------------------------------------
// 【題目對照 - 架構圖 (投影片 p.20)】: 頂層結構化設計 (structural description)
// ----------------------------------------------------------------------------
module lab3_3 (
    // 【題目對照 p.18】: Input: clock (1 bit) -> 使用 CLOCK_50 (50 MHz)
    input        clock,

    // 【題目對照 p.18, p.19】: Input: reset (1 bit) -> 使用 SW0 (低位準非同步重置)
    input        reset,

    // 【題目對照 p.18】: Output: G (1 bit) -> 使用 LEDR0 顯示輸出綠燈
    output       g,

    // 【題目對照 p.18】: Output: Y (1 bit) -> 使用 LEDR1 顯示輸出黃燈
    output       y,

    // 【題目對照 p.18】: Output: R (1 bit) -> 使用 LEDR2 顯示輸出紅燈
    output       r,

    // 【題目對照 p.18】: Output: out (7 bits) -> 使用 HEX06～HEX00 顯示倒數數字
    output [6:0] out
);

    // 【題目對照 p.20 架構圖】: 連接除頻器輸出至控制器之 1 Hz 時脈訊號 (clock_div)
    wire       clock_div;

    // 【題目對照 p.20 架構圖】: 連接控制器輸出至七段顯示器之 4-bit 倒數計數值 (count)
    wire [3:0] count;

    // ------------------------------------------------------------------------
    // 【題目對照 p.20 項目 5 & 7】:
    // Frequency Divider (sequential circuit) 將 clock 頻率從 50 MHz 降為 1 Hz
    // ------------------------------------------------------------------------
    FrequencyDivider u_FrequencyDivider (
        .clock     (clock),     // 接板載 50 MHz 時脈 (CLOCK_50)
        .reset     (reset),     // 接低位準非同步重置 (SW0)
        .clock_div (clock_div)  // 輸出 1 Hz 除頻時脈
    );

    // ------------------------------------------------------------------------
    // 【題目對照 p.20 項目 7, p.21】:
    // traffic_light_controller 模組 (循序 + 組合電路)
    // ------------------------------------------------------------------------
    TrafficLightController u_TrafficLightController (
        .clock (clock_div), // 輸入 1 Hz 運作時脈
        .reset (reset),     // 輸入低位準非同步重置 (SW0)
        .g     (g),         // 輸出綠燈致能訊號 (LEDR0)
        .y     (y),         // 輸出黃燈致能訊號 (LEDR1)
        .r     (r),         // 輸出紅燈致能訊號 (LEDR2)
        .count (count)      // 輸出 4-bit 倒數數字 (0~15)
    );

    // ------------------------------------------------------------------------
    // 【題目對照 p.20 項目 7】:
    // Seven Display 控制模組為組合電路，將 count 轉為七段顯示器控制訊號
    // ------------------------------------------------------------------------
    SevenDisplay u_SevenDisplay (
        .tmp (count), // 輸入 4-bit 倒數計數值
        .out (out)    // 輸出 7-bit HEX06~HEX00 顯示驅動訊號
    );

endmodule


// ============================================================================
// 【題目對照 p.20 項目 5】:
// Frequency Divider 模組: FPGA 之 clock 為 50 MHz，藉由計數器降為 1 Hz (循序電路)
// ============================================================================
module FrequencyDivider (
    input      clock,    // 50 MHz 原生振盪時脈
    input      reset,    // 低位準非同步重置
    output reg clock_div // 1 Hz 輸出時脈 (正緣間隔 1 秒)
);

    // NOTE: 25-bit 計數器，足夠計算至 25,000,000
    reg [24:0] cont;

    // 【題目對照 p.19 項目 2】: 使用正緣同步電路 (posedge clock)，低位準非同步重置 (negedge reset)
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            // 重置時清除除頻訊號與計數器
            clock_div <= 1'b0;
            cont      <= 25'd0;
        end else if (cont == 25'd24_999_999) begin
            // NOTE: 50 MHz 週期為 20 ns，累加 25,000,000 次剛好為 0.5 秒，翻轉電位產生 1 Hz 方波
            cont      <= 25'd0;
            clock_div <= ~clock_div;
        end else begin
            cont <= cont + 1'b1;
        end
    end

endmodule


// ============================================================================
// 【題目對照 p.21】:
// Traffic_light_controller
// 會用到 2 個 combinational 電路、1 個 sequential 電路當成 Controller，
// 控制紅綠燈的燈號變化。
// ============================================================================
module TrafficLightController (
    input            clock, // 1 Hz 循序運作時脈
    input            reset, // 【題目對照 p.19 項目 2】: 低位準非同步重置 (SW0)
    output reg       g,     // 【題目對照 p.18】: 綠燈 G (LEDR0)
    output reg       y,     // 【題目對照 p.18】: 黃燈 Y (LEDR1)
    output reg       r,     // 【題目對照 p.18】: 紅燈 R (LEDR2)
    output reg [3:0] count  // 【題目對照 p.21】: 倒數結果 count，輸出給七段顯示器
);

    // 【題目對照 p.19 項目 1】: 紅綠燈變化順序：綠 -> 黃 -> 紅
    parameter S_GREEN  = 2'd0; // 綠燈狀態 (倒數 15 秒)
    parameter S_YELLOW = 2'd1; // 黃燈狀態 (倒數 5 秒)
    parameter S_RED    = 2'd2; // 紅燈狀態 (倒數 10 秒)

    reg [1:0] CurrentState, NextState;

    // ------------------------------------------------------------------------
    // 【題目對照 p.21 - 組合邏輯 1】:
    // 1 個 combinational 電路根據目前狀態 (current state) 及倒數數字
    // 計算下一個狀態 (next state) 是什麼狀態
    // 【題目對照 p.20 項目 6】:
    // 在 state machine 加入條件判斷，在每個燈號的計數器倒數到 0 時切換 state，
    // 變化成其他燈號
    // ------------------------------------------------------------------------
    always @(*) begin
        case (CurrentState)
            S_GREEN: begin
                // 【題目對照 p.22】: 綠燈從 15 倒數到 0，接著燈號轉變成黃燈
                NextState = (count == 4'd0) ? S_YELLOW : S_GREEN;
            end

            S_YELLOW: begin
                // 【題目對照 p.22】: 黃燈從 5 倒數到 0，接著燈號轉變成紅燈
                NextState = (count == 4'd0) ? S_RED : S_YELLOW;
            end

            S_RED: begin
                // 【題目對照 p.22】: 紅燈從 10 倒數到 0，倒數結束後，燈號回到綠燈
                NextState = (count == 4'd0) ? S_GREEN : S_RED;
            end

            default: begin
                NextState = S_GREEN;
            end
        endcase
    end

    // ------------------------------------------------------------------------
    // 【題目對照 p.21 - 循序邏輯】:
    // sequential 電路則會在時脈正緣時，將 combinational 電路計算出來 next state 的狀態，
    // 更新到 current state 中，另外，會使用 count 計算倒數結果，並將計算完的倒數結果輸出給七段顯示器。
    // 【題目對照 p.19 項目 2】: 使用正緣同步電路，低位準非同步重置。
    // ------------------------------------------------------------------------
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            // 【題目對照 p.19 項目 3】:
            // 當 reset 訊號為 0，CurrentState 重置為綠燈，倒數數字重置為 15。
            CurrentState <= S_GREEN;
            count        <= 4'd15; // 綠燈初始秒數為 15
        end else begin
            // 【題目對照 p.19 項目 4 & p.21】:
            // 當 reset 訊號為 1，在時脈正緣時將 next state 的狀態更新到 current state
            CurrentState <= NextState;

            // 【題目對照 p.20 項目 6 & p.22】:
            // 計數器倒數到 0 時，載入下一個燈號的目標倒數秒數
            if (count == 4'd0) begin
                case (CurrentState)
                    // 綠燈 (15秒) 結束 -> 載入黃燈倒數 5 秒 (題目 p.22: 並且從 5 開始倒數到 0)
                    S_GREEN:  count <= 4'd5;

                    // 黃燈 (5秒) 結束  -> 載入紅燈倒數 10 秒 (題目 p.22: 並且從 10 開始倒數到 0)
                    S_YELLOW: count <= 4'd10;

                    // 紅燈 (10秒) 結束 -> 回到綠燈倒數 15 秒 (題目 p.22: 倒數結束後，燈號回到綠燈，從 15 倒數)
                    S_RED:    count <= 4'd15;

                    default:  count <= 4'd15;
                endcase
            end else begin
                // 【題目對照 p.19 項目 1】: 根據燈號的變化進行倒數 (每秒減 1)
                count <= count - 1'b1;
            end
        end
    end

    // ------------------------------------------------------------------------
    // 【題目對照 p.21 - 組合邏輯 2】:
    // 另 1 個 combinational 電路依據目前狀態 (current state) 輸出對應的 G、Y、R 燈號
    // 【題目對照 p.22】:
    // - 綠燈: LEDR0 會亮，其餘 LED1、LED2 不會亮 (G=1, Y=0, R=0)
    // - 黃燈: LEDR1 會亮，其餘 LED0、LED2 不會亮 (G=0, Y=1, R=0)
    // - 紅燈: LEDR2 會亮，其餘 LED0、LED1 不會亮 (G=0, Y=0, R=1)
    // ------------------------------------------------------------------------
    always @(*) begin
        case (CurrentState)
            S_GREEN: begin
                g = 1'b1; // LEDR0 亮
                y = 1'b0; // LEDR1 滅
                r = 1'b0; // LEDR2 滅
            end

            S_YELLOW: begin
                g = 1'b0; // LEDR0 滅
                y = 1'b1; // LEDR1 亮
                r = 1'b0; // LEDR2 滅
            end

            S_RED: begin
                g = 1'b0; // LEDR0 滅
                y = 1'b0; // LEDR1 滅
                r = 1'b1; // LEDR2 亮
            end

            default: begin
                g = 1'b0;
                y = 1'b0;
                r = 1'b0;
            end
        endcase
    end

endmodule


// ============================================================================
// 【題目對照 p.18, p.19 項目 1, p.20 項目 7】:
// Seven Display 控制模組為組合電路 (combinational circuit)
// 功能: 將 count 數值轉為七段顯示器控制訊號，使用 HEX06～HEX00 顯示輸出 out 的 7 bits
// 特性: DE2-115 為共陽極 (Active Low，0 點亮、1 熄滅)
//       輸出格式 out[6:0] = {HEX06, HEX05, HEX04, HEX03, HEX02, HEX01, HEX00}
// ============================================================================
module SevenDisplay (
    input      [3:0] tmp, // 4-bit 倒數數字輸入 (0~15)
    output reg [6:0] out  // 7-bit 七段顯示器筆畫控制輸出
);

    always @(*) begin
        case (tmp)
            // 0 ~ 9: 標準十進制數字顯示
            4'h0: out = 7'b100_0000; // 顯示 0 (HEX06 熄滅，HEX05~HEX00 點亮)
            4'h1: out = 7'b111_1001; // 顯示 1
            4'h2: out = 7'b010_0100; // 顯示 2
            4'h3: out = 7'b011_0000; // 顯示 3
            4'h4: out = 7'b001_1001; // 顯示 4
            4'h5: out = 7'b001_0010; // 顯示 5 (黃燈初始秒數)
            4'h6: out = 7'b000_0010; // 顯示 6
            4'h7: out = 7'b111_1000; // 顯示 7
            4'h8: out = 7'b000_0000; // 顯示 8
            4'h9: out = 7'b001_0000; // 顯示 9

            // 10 ~ 15: 4-bit 十六進制字元顯示 (支援紅燈 10 秒、綠燈 15 秒)
            4'hA: out = 7'b000_1000; // 顯示 A (代表 10，紅燈初始秒數)
            4'hB: out = 7'b000_0011; // 顯示 b (代表 11)
            4'hC: out = 7'b100_0110; // 顯示 C (代表 12)
            4'hD: out = 7'b010_0001; // 顯示 d (代表 13)
            4'hE: out = 7'b000_0110; // 顯示 E (代表 14)
            4'hF: out = 7'b000_1110; // 顯示 F (代表 15，綠燈初始秒數)

            default: out = 7'b111_1111; // NOTE: 避免推斷出 Latch 鎖存器
        endcase
    end

endmodule
