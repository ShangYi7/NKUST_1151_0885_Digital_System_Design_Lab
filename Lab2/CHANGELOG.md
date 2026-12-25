# Changelog

## 更新日期: 2026-12-25
### 更動項目
- 解決 `lab2_1.v` 無法編譯：輸出未宣告為 `reg`、埠清單多一個逗號；重寫並補上腳位設定。
- 解決 `lab2_3.v` 與腳位檔對不起來：`count` 只有 1 bit、上下數方向相反、埠名與 `.qsf` 不同；改用 `main.v` 內的正確版本。
- 解決 `lab2_2_tb.v` 無法編譯：引用的 `Time_s` 不存在，改為 `cont`。
- **修改檔案**：
  - `lab2_1/lab2_1.v`
  - `lab2_1/lab2_1.qsf`
  - `lab2_1/lab2_1.qpf`
  - `lab2_1/lab2_1_tb.v`
  - `lab2_2/lab2_2_tb.v`
  - `lab2_3/lab2_3.v`
  - `CHANGELOG.md`

## 更新日期: 2026-11-04
### 更動項目
- 完成 Lab2-3 七段顯示器上下計數器（`lab2_3.v`）電路設計與結構化描述（Structural Description）。
- 重構並大幅精簡 `lab2_3.v` 程式碼，保留投影片規定的三大子模組（`FrequencyDivider`、`Up_Down_Counter`、`SevenDisplay`）與 Structural Description 架構，精簡至 70 行以內。
- 修正 `SevenDisplay` 子模組中 `out` 未宣告為 `output reg [6:0]` 導致 Quartus Error (10137) 的問題，並修正 `count` 輸入寬度為 `[3:0]`。
- 修正頂層模組 `lab2_3` 中 `out` 誤宣告為 `reg` 的問題，恢復為連線輸出 `output [6:0] out`。
- 修正 `FrequencyDivider` 計數上限數值錯誤（`25999999` 修正為 `24999999`）。
- 實作三大子模組：
  1. `FrequencyDivider`：利用 25 位元計數器將 50 MHz 時脈每 25,000,000 週期（0.5 秒）反相一次，產生 1 Hz 50% 責任週期時脈訊號。
  2. `Up_Down_Counter`：正緣同步與低位準非同步重置之 4 位元上下計數器，支援 `Up_Down=1` 向上（0~15）及 `Up_Down=0` 向下（15~0）循環計數。
  3. `SevenDisplay`：純組合電路，將 4 位元數值轉碼為 DE2-115 共陽極七段顯示器 `HEX0[6:0]` 控制訊號（0 為亮，1 為暗）。
- 於 `lab2_3.qsf` 中完整配置 DE2-115 實體接腳（時脈 `PIN_Y2`、SW1 `PIN_AC28`、SW0 `PIN_AB28`、HEX00~HEX06 `PIN_G18`~`PIN_H22`）。
- 新增 `lab2_3_tb.v` 測試平台進行行為模擬，驗證 0~15 (F) 往上與往下循環計數及非同步重置功能完全正常。
- 完成 Lab2-2 4位元 LED 跑馬燈電路模組與除頻計數設計。
- 修正 `lab2_2.v` 模組介面宣告錯誤（去除重複輸出 port 宣告，並將 `out` 設為 4 位元暫存器型態 `output reg [3:0]`）。
- 實作 50 MHz 轉 1 秒的 26 位元計數器（計數 50,000,000 次），並完成正緣觸發搭配低位準非同步重置（`negedge reset` 重置為 `4'b0001`）。
- 實作方向控制：當 `select` 為 1 時使用左移運算子（`<<`）向左循環移動；當 `select` 為 0 時使用右移運算子（`>>`）向右循環移動。
- 於 `lab2_2.qsf` 中新增 `lab2_2.v` 檔案關聯設定。
- **修改檔案**：
  - `lab2_3/lab2_3.v`
  - `lab2_3/lab2_3.qsf`
  - `lab2_3/lab2_3_tb.v`
  - `lab2_2/lab2_2.v`
  - `lab2_2/lab2_2.qsf`
  - `lab2_2/lab2_2_tb.v`
