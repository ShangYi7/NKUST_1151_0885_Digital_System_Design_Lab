# Changelog

## 更新日期: 2026-12-25
### 更動項目
- 新增 Lab1 三題，原本沒有這個資料夾的設計檔。
  - `lab1_1` Priority Encoder：for 迴圈由低位掃到高位，後面的指定蓋掉前面的；全 0 輸出 15。
  - `lab1_2` Target：四個 `hit_check` 各自計算 (x-a)²+(y-b)² ≤ 4，再把命中數相加。
  - `lab1_3` Pipeline：三級 DFF，Z 由 DFF2、X 由 DFF3 之後的組合電路輸出。
  - `.vwf` 依投影片第 5、9、13 頁參考波形設定輸入，並寫入預期輸出；用 `quartus_eda --check_outputs` 轉成 testbench 後 ModelSim 比對通過。
- **修改檔案**：
  - `Lab1.pdf`
  - `lab1_1/lab1_1.qpf`
  - `lab1_1/lab1_1.qsf`
  - `lab1_1/lab1_1.v`
  - `lab1_1/lab1_1.vwf`
  - `lab1_1/lab1_1_tb.v`
  - `lab1_2/lab1_2.qpf`
  - `lab1_2/lab1_2.qsf`
  - `lab1_2/lab1_2.v`
  - `lab1_2/lab1_2.vwf`
  - `lab1_2/lab1_2_tb.v`
  - `lab1_3/lab1_3.qpf`
  - `lab1_3/lab1_3.qsf`
  - `lab1_3/lab1_3.sdc`
  - `lab1_3/lab1_3.v`
  - `lab1_3/lab1_3.vwf`
  - `lab1_3/lab1_3_tb.v`
  - `CHANGELOG.md`
