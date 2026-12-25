# Verilog 作業資料夾分類說明

這個資料夾用來整理單一份 Verilog 作業。分類方式依照實際作業流程排列: 先保留老師給的原始檔, 再撰寫設計檔, 接著用 ModelSim 做前段模擬, 再用 Quartus II 編譯, 最後回到 ModelSim 做編譯後測試。

## 資料夾結構

```text
ex/
  00_given/
  01_design/
  02_modelsim_pre/
  03_quartus/
  04_modelsim_post/
```

## 分類用途

### 00_given

放老師提供的原始檔案。

建議放:

- 作業說明 PDF
- 老師給的 Verilog 範例檔
- 老師給的 testbench
- 題目要求或參考資料

原則: 這裡的檔案不要直接修改。需要改的檔案先複製到 `01_design` 或其他工作資料夾。

### 01_design

放自己實作或修改後的 Verilog 設計檔。

建議放:

- `.v` 設計檔
- top module
- 子模組
- 自己完成的版本

範例:

```text
01_design/
  FA.v
  RCA.v
```

### 02_modelsim_pre

放 Quartus 編譯前的 ModelSim 測試資料。

用途:

- 檢查 Verilog 語法
- 跑 testbench
- 看 waveform
- 確認功能邏輯正確

建議放:

- testbench
- ModelSim 專案檔
- `.do` script
- 模擬波形設定
- 初步測試紀錄

範例流程:

```text
vlog ../01_design/*.v
vlog tb.v
vsim work.tb
run -all
```

### 03_quartus

放 Quartus II 13.1 專案與編譯結果。

用途:

- 建立 Quartus project
- 設定 top-level entity
- synthesis / compile
- 檢查是否能成功編譯
- 產生 post-synthesis 或 post-fit 模擬需要的檔案

常見檔案或資料夾:

```text
03_quartus/
  project.qpf
  project.qsf
  db/
  incremental_db/
  output_files/
  simulation/
```

注意: Quartus 會產生很多暫存資料, 不一定都需要繳交。

### 04_modelsim_post

放 Quartus 編譯後的 ModelSim 最終測試。

用途:

- 使用 Quartus 產生的 netlist 或 simulation output 再測一次
- 確認編譯後結果仍符合 testbench
- 保留最終 waveform 或測試紀錄

建議放:

- post-synthesis simulation script
- post-fit simulation script
- 最終測試用 testbench
- 最終 waveform 設定
- 測試結果截圖或紀錄

## 建議作業流程

1. 將老師給的檔案放進 `00_given`。
2. 複製需要修改的 `.v` 檔到 `01_design`。
3. 在 `01_design` 完成設計。
4. 在 `02_modelsim_pre` 使用 ModelSim 做第一次功能測試。
5. 在 `03_quartus` 建立 Quartus II 專案並編譯。
6. 在 `04_modelsim_post` 使用 Quartus 編譯後的結果做最終測試。

## 命名原則

資料夾前面的數字代表流程順序。

```text
00_given          老師原始檔
01_design         自己寫的設計檔
02_modelsim_pre   Quartus 前的 ModelSim 測試
03_quartus        Quartus 專案與編譯
04_modelsim_post  Quartus 後的 ModelSim 測試
```

這樣排序後, Windows 檔案總管會自然照作業流程顯示。

## 繳交建議

如果老師沒有要求繳交 Quartus 或 ModelSim 的完整專案, 建議另外建立:

```text
05_submit/
```

只放最後要交的乾淨檔案, 例如:

```text
05_submit/
  FA.v
  RCA.v
  tb.v
  README.md
```

不要把 ModelSim 的 `work/`, Quartus 的 `db/`, `incremental_db/` 等暫存資料一起繳交, 除非老師明確要求。
