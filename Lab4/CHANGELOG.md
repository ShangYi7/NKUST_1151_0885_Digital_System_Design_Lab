# Changelog

## 更新日期: 2026-12-25
### 更動項目
- 新增 `lab4_2` 反應遊戲與 `lab4_3` 節奏遊戲：單一 50MHz 時脈加計數脈波，按鍵用 `key_press` 除彈跳 10ms 並轉成單一 clock 脈波。
- `lab4_3` 命中 LEDR15 加 10 分，LEDR17/16/14/13 加 5 分，其他扣 5 分；SW 選 2/4/8/16Hz。
- **修改檔案**：
  - `lab4_2/lab4_2.qpf`
  - `lab4_2/lab4_2.qsf`
  - `lab4_2/lab4_2.sdc`
  - `lab4_2/lab4_2.v`
  - `lab4_2/lab4_2_tb.v`
  - `lab4_3/lab4_3.qpf`
  - `lab4_3/lab4_3.qsf`
  - `lab4_3/lab4_3.sdc`
  - `lab4_3/lab4_3.v`
  - `lab4_3/lab4_3_tb.v`
  - `CHANGELOG.md`

## 更新日期: 2026-11-05
### 更動項目
- 完成 Lab4-1 除彈跳電路設計與全流程硬體編譯驗證 [lab4_1.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab4/lab4_1/lab4_1.v)：
  - **現象需求**：於 DE2-115 開發板上實現按鍵除彈跳電路。低位準重置 (KEY0) 時 LEDR 只亮最右邊第一顆 (LEDR[0]=1) 且七段顯示器顯示 0；每按一次 KEY3，LEDR 往左循環位移一位 (LEDR[17]=1 時回到 LEDR[0]=1)，七段顯示器從 0 累加至 15 (F) 循環回到 0。
  - **技術實作**：
    1. **除彈跳模組 (`deb_KEYy`)**：參照投影片 p.4 規範實作計數器濾波機制，當 `KEY_clk ^ KEY` 觸發時累加計數，連續維持相同狀態達到 `DEBOUNCE_LIMIT` (預設 1000 週期) 方更新 `KEY_clk`，有效濾除機械彈跳雜訊。
    2. **邊緣偵測 (Edge Detection)**：在 50MHz 時脈網域下同步取樣 debounced 訊號，偵測由 1 轉 0 之負緣（按下瞬間），產生單一週期脈衝 `key3_pressed`，徹底避免按鍵按住時造成連續觸發。
    3. **循環位移與十六進制計數**：在 `key3_pressed` 脈衝驅動下執行 `{ledr[16:0], ledr[17]}` 循環左移，並透過 4-bit 計數器自然溢位達成 0~F 循環。
    4. **七段顯示解碼器 (`SevenDisplay`)**：實作共陽極 (Active-Low) 解碼邏輯，將 0~15 數值正確輸出至 HEX0 (0~9, A, b, C, d, E, F)。
    5. **模擬與 Quartus 合成驗證**：建立 [lab4_1_tb.v](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab4/lab4_1/lab4_1_tb.v) 模擬驗證彈跳雜訊濾除與連續 18 次按鍵位移／進位循環（全數通過），並完成 [lab4_1.qsf](file:///g:/code/Program/Verilog/NKUST_1151_0885_Digital_System_Design_Lab/Lab4/lab4_1/lab4_1.qsf) DE2-115 引腳對應配置與 Quartus II 64-Bit 全流程編譯，生成最新燒錄檔 `output_files/lab4_1.sof`（0 錯誤）。
  - **修改檔案**：
    - `lab4_1/lab4_1.v`
    - `lab4_1/lab4_1_tb.v`
    - `lab4_1/lab4_1.qsf`
    - `CHANGELOG.md`

