// Lab7-1 指撥開關控制 SRAM (純組合電路，不需要 clock / reset)
// SW[14:7] 資料   SW[6:3] 位址   SW[2] 1:高 8 位元 / 0:低 8 位元
// SW[1]    1:讀取 / 0:寫入      SW[0] SRAM CE_N：0 致能 / 1 關閉
//
// 寫入步驟：SW[0]=1 -> 設好資料、位址、高低位、SW[1]=0 -> SW[0]=0 -> SW[0]=1
// (先關掉 CE 再換位址，否則撥開關途中經過的位址也會被寫到)
module lab7_1(
    input  [14:0] SW,
    output [15:0] LEDR,
    output [19:0] SRAM_ADDR,
    inout  [15:0] SRAM_DQ,
    output        SRAM_CE_N, SRAM_WE_N, SRAM_OE_N, SRAM_LB_N, SRAM_UB_N
);
    wire [7:0] data = SW[14:7];
    wire       high = SW[2];
    wire       mode = SW[1];            // 1 讀、0 寫

    assign SRAM_ADDR = {16'd0, SW[6:3]};
    assign SRAM_CE_N = SW[0];
    assign SRAM_WE_N = mode;
    assign SRAM_OE_N = ~mode;

    // 讀取時高低 8 位元都要；寫入時只開啟被選到的那一半
    assign SRAM_LB_N = mode ? 1'b0 : high;
    assign SRAM_UB_N = mode ? 1'b0 : ~high;

    // 只有寫入時才由 FPGA 驅動資料匯流排，其餘時間放開 (高阻抗)
    assign SRAM_DQ = mode ? 16'hzzzz : {data, data};

    // 沒有在讀取時匯流排沒有有效資料，LED 熄滅
    assign LEDR = (mode && !SRAM_CE_N) ? SRAM_DQ : 16'd0;
endmodule
