# Changelog

## 更新日期: 2026-12-25
### 更動項目
- 新增 `LBP`：6 狀態 FSM，3x3 視窗往右滑，每個 pixel 只再讀 3 筆；`gray_ready` 為 1 才開始讀取。
- ModelSim 前模擬 PASS (1,008,062.5 ns)；Quartus 編譯 0 錯誤；後模擬 (SDF) PASS。
- `testfixture_post.v` 只把 `CYCLE` 由 12.5 改為 40ns，原因同 HW2。
- **修改檔案**：
  - `00_given/2016.pdf`
  - `00_given/LBP.v`
  - `00_given/golden1.dat`
  - `00_given/pattern1.dat`
  - `00_given/testfixture.v`
  - `00_given/範例練習_HW1~HW3(v20261203).pdf`
  - `01_design/LBP.v`
  - `02_modelsim_pre/golden1.dat`
  - `02_modelsim_pre/pattern1.dat`
  - `02_modelsim_pre/run_tb.do`
  - `03_quartus/LBP.qpf`
  - `03_quartus/LBP.qsf`
  - `03_quartus/LBP.sdc`
  - `04_modelsim_post/golden1.dat`
  - `04_modelsim_post/pattern1.dat`
  - `04_modelsim_post/run_post.do`
  - `04_modelsim_post/testfixture_post.v`
  - `05_submit/LBP.v`
  - `CHANGELOG.md`
