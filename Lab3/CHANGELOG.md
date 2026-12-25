# Changelog

## 更新日期: 2026-12-25
### 更動項目
- 解決 `lab3_2.v` 未寫完：改用同資料夾 `lab3_2.v.bak` 的完整版，埠名與 `.qsf` 相符。
- 解決 `lab3_1_tb.v`、`lab3_3_tb.v` 無法編譯：前者引用不存在的模組而重寫，後者把 `u_TrafficLightController.count` 改為 `u_traffic_light_controller.conts`。
- **修改檔案**：
  - `lab3_1/lab3_1_tb.v`
  - `lab3_2/lab3_2.v`
  - `lab3_3/lab3_3_tb.v`
  - `CHANGELOG.md`

## 更新日期: 2026-11-05
### 更動項目
- 完成 [lab3_3.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_3/lab3_3.v) 頂層連接埠型態修復與全流程模擬驗證：
  - **現象需求**：解決頂層連接埠 `out` 宣告為 `reg` 導致 Quartus 出現 `Error (10663): output port "out" must be connected to a structural net`，並將 1-bit `conts` 修正為 4-bit 匯流排以正確驅動七段顯示器。
  - **技術實作**：
    1. 將頂層 `out` 埠改為純 `output [6:0] out`（wire/net 型態），符合連接子模組輸出之硬體語法。
    2. 將中間連線宣告修正為 `wire [3:0] conts;`，完整傳遞 4-bit 倒數數值至 `SevenDisplay`。
    3. 透過 iverilog 模擬驗證綠燈（15/F 到 0）、黃燈（5 到 0）、紅燈（10/A 到 0）以及燈號 LEDR0~LEDR2 切換全數正常。
    4. 透過 Quartus II 64-Bit 完成 Map、Fit、Asm 全流程編譯，生成最新燒錄檔 `output_files/lab3_3.sof`（0 錯誤）。
  - **修改檔案**：
    - `lab3_3/lab3_3.v`
    - `CHANGELOG.md`

- 於 [main.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/main.v) 建立逐行對照題目投影片之紅綠燈硬體描述程式碼與詳盡註解：
  - **現象需求**：為方便程式查閱、報告整理與助教驗證，需將實習投影片 p.18~p.22 的所有規範條款逐字逐句與 Verilog 程式碼進行一對一對應註解。
  - **技術實作**：
    1. **頂部規範摘要**：建立 p.18 引腳分配、p.19~p.20 循序時序規格與 p.21 控制器三段式分工（2 組合 + 1 循序）之對應目錄。
    2. **模組與連接逐行標註**：
       - `lab3_3` 頂層模組：逐個對應 `clock` (50MHz)、`reset` (SW0)、`g` (LEDR0)、`y` (LEDR1)、`r` (LEDR2) 及 `out` (HEX06~HEX00)。
       - `FrequencyDivider`：標註 50MHz 透過 25,000,000 計數器降為 1Hz 之時序原理。
       - `TrafficLightController`：清楚區隔「組合邏輯 1（NextState 計算）」、「循序邏輯（正緣狀態更新與倒數）」與「組合邏輯 2（燈號 G/Y/R 輸出解碼）」，並標註綠燈 15 秒、黃燈 5 秒、紅燈 10 秒之切換條件與非同步重置。
       - `SevenDisplay`：標註共陽極 0 點亮特性與 4-bit（0~15）十六進制對照。
    3. 通過 iverilog 語法檢測，確保編譯零錯誤。
  - **修改檔案**：
    - `main.v`
    - `CHANGELOG.md`

- 修復 [lab3_1.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_1/lab3_1.v) 摩爾狀態機多重驅動短路與數值更新邏輯：
  - **現象需求**：解決重置區塊中對 `NextState` 重複賦值導致 Quartus 合成出現 `Error (10028): Can't resolve multiple constant drivers` 錯誤，並確保狀態機與七段顯示器能隨 1Hz 時脈順利跳號。
  - **技術實作**：
    1. 移除 `always @(posedge clock_div or negedge reset)` 重置分支中多餘的 `NextState <= 0;`，消除組合邏輯與循序邏輯同時驅動 `NextState` 的短路問題。
    2. 在重置分支中明確初始化 `CurrentState <= 0;` 與 `tmp <= 0;`。
    3. 狀態轉移時同步執行 `tmp <= NextState; CurrentState <= NextState;`，使七段顯示輸出與內部狀態即時推進。
    4. 透過 iverilog 與 vvp 執行雙模式完整行為模擬驗證（`in = 0` 循序遞增與 `in = 1` 跳躍循環全數正確），並透過 Quartus II 64-Bit 重新編譯生成最新燒錄檔 `output_files/lab3_1.sof`。
  - **修改檔案**：
    - `lab3_1/lab3_1.v`
    - `CHANGELOG.md`

- 完成 Lab3-3 紅綠燈系統硬體電路設計 [lab3_3.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_3/lab3_3.v)：
  - **現象需求**：使用者需於 DE2-115 上實現紅綠燈時序控制系統，預設與非同步重置時進入綠燈並倒數 15 秒，倒數歸零後依序切換為黃燈倒數 5 秒、紅燈倒數 10 秒，倒數結束後再循環回綠燈，且燈號對應 LEDR0~LEDR2、秒數呈現於 HEX0 七段顯示器。
  - **技術實作**：
    1. **結構化頂層模組 (`lab3_3`)**：串接 50MHz 轉 1Hz 除頻器 (`FrequencyDivider`)、紅綠燈控制器 (`TrafficLightController`) 與七段顯示器解碼器 (`SevenDisplay`)。
    2. **紅綠燈控制器模組 (`TrafficLightController`)**：遵循投影片規範實作「2 個組合邏輯 + 1 個循序邏輯」架構：
       - **組合邏輯 1（次狀態轉移邏輯）**：依據當前狀態與 `count == 0` 條件，決定次狀態由綠燈轉黃燈、黃燈轉紅燈或紅燈轉綠燈。
       - **循序邏輯（狀態更新與倒數計數）**：在 1Hz 時脈正緣時同步更新狀態；當 `count == 0` 時分別載入對應燈號初始秒數（綠 15、黃 5、紅 10），其餘週期遞減倒數；支援 `reset = 0` 低位準非同步重置至綠燈 15 秒。
       - **組合邏輯 2（燈號輸出解碼）**：依據當前狀態輸出綠燈致能 `g` (LEDR0)、黃燈致能 `y` (LEDR1) 與紅燈致能 `r` (LEDR2)。
    3. **七段顯示器解碼 (`SevenDisplay`)**：以 0 點亮之共陽極 Active-Low 表格，完整支援 4-bit 倒數數值 0~15（HEX0 顯示 0~F 十六進制字元）。
- 建立全自動化測試驗證平台 [lab3_3_tb.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_3/lab3_3_tb.v)：
  - 旁路除頻器加速模擬，涵蓋低位準非同步重置、綠燈 15 秒逐秒倒數、黃燈 5 秒逐秒倒數、紅燈 10 秒逐秒倒數、循環回綠燈及運作途中突發非同步重置等多項測試情境。
  - 透過 iverilog 與 vvp 執行模擬驗證全數通過（ALL TESTS PASSED）並產出波形檔 `lab3_3_sim.vcd`。
- 配置 DE2-115 引腳分配與 Quartus 專案檔 [lab3_3.qsf](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_3/lab3_3.qsf)：
  - 完整設定 `clock` (PIN_Y2)、`reset` (PIN_AB28/SW0)、`g` (PIN_G19/LEDR0)、`y` (PIN_F19/LEDR1)、`r` (PIN_E19/LEDR2) 及 `out[6:0]` (HEX0)，透過 Quartus II 64-Bit 完成 Map、Fit、Asm 全流程編譯，生成可燒錄檔 `output_files/lab3_3.sof`。
- **修改檔案**：
  - `lab3_3/lab3_3.v`
  - `lab3_3/lab3_3_tb.v`
  - `lab3_3/lab3_3.qsf`
  - `CHANGELOG.md`

- 大幅簡化 [lab3_2.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_2/lab3_2.v) 程式結構，回歸最基礎的教學語法：
  - **現象需求**：移除 `function`、`localparam` 與過於複雜的高階語法，全面改用學生最熟悉的基礎 `always @(*)`、`case` 與 `if-else`，避免過多複雜度。
  - **技術實作**：
    1. 移除 `function [6:0] hex2seg` 函式宣告，改為在 `always @(*)` 中直接以最基礎的 `case` 進行七段顯示器解碼。
    2. 移除所有 `localparam` 常數宣告，特殊字元直接指派標準七段二進制數值（如負號 `7'b011_1111`、空白 `7'b111_1111`、`NAN`、`UNdF`）。
    3. 全模組純以 `reg`、`case` 與 `if-else` 完成所有四則運算與顯示邏輯。
    4. 重新透過 iverilog 模擬（26 項測試全數通過）與 Quartus II 64-Bit 分析合成驗證（0 錯誤 0 警告）。
  - **修改檔案**：
    - `lab3_2/lab3_2.v`
    - `CHANGELOG.md`

- 全面改用純 `reg` 程序結構重構 [lab3_2.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_2/lab3_2.v)：
  - **現象需求**：移除模組內所有的 `wire` 訊號宣告與 `assign` 連續賦值語法，將整個電路架構統一為純 `reg` 程序性賦值，使代碼更加集中精簡。
  - **技術實作**：
    1. 將模組對外輸出埠直接宣告為 `output reg [6:0] HEX0 ~ HEX7`。
    2. 將輸入解析、整數合成、ALU 運算、位數拆解及七段顯示控制的所有內部中間訊號全數宣告為 `reg`。
    3. 將所有賦值邏輯完整封裝於單一 `always @(*)` 組合邏輯區塊中，順序執行計算，完全不使用任何 `wire` 與 `assign`。
    4. 透過 iverilog 執行 26 項全方位驗證全數通過（ALL 26 TESTS PASSED），並透過 Quartus II 64-Bit 完成 Map、Fit、Asm 全流程編譯，生成最新燒錄檔 `output_files/lab3_2.sof`。
  - **修改檔案**：
    - `lab3_2/lab3_2.v`
    - `CHANGELOG.md`

- 重構 [lab3_2.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_2/lab3_2.v) 語意與註解設計：
  - **現象需求**：移除專案程式碼與說明中所有「BCD」相關概念與命名包裝，回歸最直觀的十進制數值合成與位數拆解，同時完整保留題目的十位/個位輸入分配與 NAN 判定規則。
  - **技術實作**：
    1. 將原「BCD 轉二進制（BCD to Binary）」說明替換為直接的「十位與個位數值合成為整數（Decimal Value Calculation）」。
    2. 將原「二進制轉 BCD（Binary to BCD）」說明替換為「答案十進制位數拆解（千、百、十、個位）（Digit Extraction for Answer Display）」。
    3. 重新執行 iverilog 模擬測試（全數 26 項驗證通過）與 Quartus II 64-Bit Analysis & Synthesis（0 錯誤 0 警告）。
  - **修改檔案**：
    - `lab3_2/lab3_2.v`
    - `CHANGELOG.md`

- 完成 Lab3-2 10 進制計算機硬體電路設計 [lab3_2.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_2/lab3_2.v)：
  - **現象需求**：使用者需於 DE2-115 上輸入兩筆 0~99 數值並以滑動開關選擇四則運算，透過七段顯示器即時呈現輸入與十進制運算結果，並在輸入非法時顯示 ` NAN`、負數時顯示負號 `-`、除以零時顯示 `UNdF`。
  - **技術實作**：
    1. **輸入解析與非數值檢查**：由 `SW[17:14]` 與 `SW[13:10]` 解析輸入 A 的十位與個位，由 `SW[9:6]` 與 `SW[5:2]` 解析輸入 B 的十位與個位，若任一位數大於 9 則判定 `is_nan = 1`。
    2. **十位與個位數值計算**：將十位與個位直接合成為整數（$A = \text{tens} \times 10 + \text{ones}$）。
    3. **四則運算與 MUX 選擇**：支援 `2'b00` 加法（$A+B$）、`2'b01` 減法（$A-B$，小於零時標記 `is_neg = 1` 並取差值絕對值）、`2'b10` 乘法（$A \times B$）、`2'b11` 除法（$A/B$，當 $B=0$ 時標記 `is_undf = 1` 並避免除以零）。
    4. **位數拆解與七段顯示控制**：將最高 9801 之運算結果拆解為千、百、十、個位；以條件優先權（`NAN` > `UNdF` > 負數 > 正數）驅動 `HEX3~HEX0`；`HEX7~HEX4` 同步顯示輸入 A 與 B 之十六進制數值。
- 建立自動化驗證測試平台 [lab3_2_tb.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_2/lab3_2_tb.v)：
  - 涵蓋 26 項驗證案例（包含投影片指定範例 $45+85=130$、$94-20=74$、$20-80=-60$、$70 \times 52=3640$、$80/8=10$、$80/0=\text{UNdF}$、$45+\text{C}5=\text{NAN}$、$94-2\text{A}=\text{NAN}$ 及邊界零值與最大值測試）。
  - 以 iverilog 與 vvp 執行模擬，全數通過（ALL 26 TESTS PASSED）並產出波形檔 `lab3_2_sim.vcd`。
- 設定 DE2-115 引腳分配與 Quartus 專案檔 [lab3_2.qsf](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_2/lab3_2.qsf)：
  - 完整設定 `SW[17:0]` 與 `HEX0~HEX7` 共 74 支引腳對應。
  - 透過 Quartus II 64-Bit 完成 Analysis & Synthesis（0 錯誤 0 警告）、Fitter 與 Assembler 編譯，產出可燒錄硬體配置檔 `output_files/lab3_2.sof`。
- **修改檔案**：
  - `lab3_2/lab3_2.v`
  - `lab3_2/lab3_2_tb.v`
  - `lab3_2/lab3_2.qsf`
  - `CHANGELOG.md`

- 為 [lab3_1.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_1/lab3_1.v) 建立完整的自動化驗證測試平台 [lab3_1_tb.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab3/lab3_1/lab3_1_tb.v)。
- 執行五大項全方位行為模擬測試：
  1. **低位準非同步重置測試**：驗證 SW1=0 時狀態確實初始化為 S0，七段顯示器輸出為 0（`7'b1000000`）。
  2. **模式一（in = 0）循序遞增測試**：驗證狀態依序 $S_0 \to S_1 \to S_2 \to S_3 \to S_4 \to S_5 \to S_0$，七段顯示器正確呈現 $0 \to 1 \to 2 \to 3 \to 4 \to 5 \to 0$。
  3. **模式二（in = 1）跳躍循環測試**：驗證狀態依序 $S_0 \to S_3 \to S_1 \to S_5 \to S_4 \to S_2 \to S_0$，七段顯示器正確呈現 $0 \to 3 \to 1 \to 5 \to 4 \to 2 \to 0$。
  4. **突發非同步重置測試**：驗證在任意運作狀態（S3）下觸發 reset=0，電路能即時非同步切回 S0。
  5. **除頻器累加與重置測試**：驗證 50MHz 計數器正緣遞增累加與非同步重置清零行為。
- 測試結果全數通過（ALL 16 TESTS PASSED），波形檔 `lab3_1_sim.vcd` 輸出正常。
- **修改檔案**：
  - `lab3_1/lab3_1_tb.v`
  - `CHANGELOG.md`
