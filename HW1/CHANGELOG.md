# Changelog

## 更新日期: 2026-12-26
### 更動項目
- `SET.v` 由 10 狀態 FSM 改寫為每個 clock 檢查一個點的版本 (53 行)：6-bit 計數器 `n` 拆成 X、Y，`in_A`、`in_B` 由組合電路同時算出，流程只用 `rst`、`valid`、`busy`、`en` 依序判斷；`valid` 為 1 的下一個 cycle 才把 `busy`、`valid` 一起歸 0，與作業 PDF 第 5 頁一致。
- 代價與效果：乘法器由共用 1 個改為 4 個 9-bit 元件，加上部分邏輯電路，邏輯元件 102 增為 141；模擬時間由 924,925 ns 縮短為 105,725 ns。
- ModelSim 前模擬與後模擬 (SDF) MD0~MD2 皆 PASS；另以 20,000 組亂數與參考算式比對，0 錯誤。
- 新增 `SET_考試對照版.v`：逐行標註內容出自作業 PDF 第 4~6 頁或需自行記憶（不採計第 9~11 頁解題思路）；依第 5 頁說明，`valid` 為 1 的下一個 cycle 才把 `busy`、`valid` 一起歸 0。MD0~MD2 與 20,000 組亂數模擬通過。
- **修改檔案**：
  - `01_design/SET.v`
  - `05_submit/SET.v`
  - `SET_考試對照版.v`
  - `03_quartus/` 編譯輸出、`04_modelsim_post/*.sdo`
  - `CHANGELOG.md`

## 更新日期: 2026-12-25
### 更動項目
- 補上作業說明 PDF 到 `00_given`；設計檔未修改，用 iverilog 重跑 MD0、MD1、MD2 皆 PASS。
- **修改檔案**：
  - `00_given/範例練習_HW1~HW3(v20261203).pdf`
  - `CHANGELOG.md`

## 更新日期: 2026-10-27
### 更動項目
- 完成 HW1「指定集合 (SET)」模組設計與模擬驗證，支援 Mode 0 (集合 A)、Mode 1 (A 交集 B) 與 Mode 2 ((A 聯集 B) - (A 交集 B)) 的 8×8 座標計數運算。
- 採用 10 狀態有限狀態機 (FSM) 架構與時間多工技術共用單一乘法器計算座標差值平方與半徑平方，降低硬體面積開銷。
- 完成 ModelSim 前段功能模擬 (MD0、MD1、MD2 全數通過，執行時間精準符合 924925 ns)。
- 建立 Quartus II 13.1 專案並通過 Cyclone IV E (EP4CE115F29C7) 合成與編譯，僅使用 1 個 DSP multiplier 與 133 個 Logic Cells。
- 完成 ModelSim 後段時序模擬 (Post-fit SDF timing simulation，MD0、MD1、MD2 全數通過)。
- **修改檔案**：
  - `01_design/SET.v`
  - `02_modelsim_pre/run_md0.do`
  - `02_modelsim_pre/run_md1.do`
  - `02_modelsim_pre/run_md2.do`
  - `02_modelsim_pre/run_all.do`
  - `03_quartus/SET.qpf`
  - `03_quartus/SET.qsf`
  - `04_modelsim_post/run_post_md0.do`
  - `04_modelsim_post/run_post_md1.do`
  - `04_modelsim_post/run_post_md2.do`
  - `05_submit/SET.v`
  - `CHANGELOG.md`

