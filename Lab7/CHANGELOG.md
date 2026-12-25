# Changelog

## 更新日期: 2026-12-25
### 更動項目
- 新增 `lab7_1` SRAM 讀寫、`lab7_2` WIFI 密碼、`lab7_3` 氣泡排序。
- `lab7_2` 只有 SET 狀態且輸滿 8 個數字才會寫入 SRAM。
- `lab7_3` 讀取 SRAM 時加 `READ_A_WAIT`、`READ_B_WAIT`，位址送出後多等一個 clock 才取資料；超過 99 顯示 EE 且不寫入。
- **修改檔案**：
  - `Lab7.pdf`
  - `lab7_1/lab7_1.qpf`
  - `lab7_1/lab7_1.qsf`
  - `lab7_1/lab7_1.v`
  - `lab7_1/lab7_1_tb.v`
  - `lab7_2/Clk_Divider.v`
  - `lab7_2/Custom_font_ROM.v`
  - `lab7_2/IR_RECEIVE.v`
  - `lab7_2/LCD.v`
  - `lab7_2/LCD_display_string.v`
  - `lab7_2/lab7_2.qpf`
  - `lab7_2/lab7_2.qsf`
  - `lab7_2/lab7_2.sdc`
  - `lab7_2/lab7_2.v`
  - `lab7_2/lab7_2_tb.v`
  - `lab7_3/Clk_Divider.v`
  - `lab7_3/Custom_font_ROM.v`
  - `lab7_3/LCD.v`
  - `lab7_3/LCD_display_string.v`
  - `lab7_3/lab7_3.qpf`
  - `lab7_3/lab7_3.qsf`
  - `lab7_3/lab7_3.sdc`
  - `lab7_3/lab7_3.v`
  - `lab7_3/lab7_3_tb.v`
  - `CHANGELOG.md`
