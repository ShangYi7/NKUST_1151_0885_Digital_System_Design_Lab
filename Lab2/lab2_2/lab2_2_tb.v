`timescale 1ns / 1ps

module lab2_2_tb;

    reg clock;
    reg reset;
    reg select;
    wire [3:0] out;

    // 實例化待測模組 (DUT)
    lab2_2 uut (
        .clock(clock),
        .reset(reset),
        .select(select),
        .out(out)
    );

    // 產生 50 MHz 時脈 (週期 20 ns: 高電位 10 ns, 低電位 10 ns)
    always #10 clock = ~clock;

    initial begin
        // 產生波形檔 (VCD)
        $dumpfile("lab2_2/lab2_2.vcd");
        $dumpvars(0, lab2_2_tb);

        // 初始化訊號
        clock = 0;
        reset = 0;
        select = 1;

        $display("========================================");
        $display("開始進行 Lab2-2 模擬驗證");
        $display("========================================");

        // 測試 1: 非同步重置測試 (reset = 0)
        #25;
        $display("[%0t ns] Reset 動作中 -> out: %b (預期: 0001)", $time, out);

        // 解除重置 (reset = 1)
        reset = 1;
        #20;
        $display("[%0t ns] 解除 Reset -> out: %b (預期: 0001)", $time, out);

        // 測試 2: select = 1 (向左亮燈：0001 -> 0010 -> 0100 -> 1000 -> 0001)
        $display("\n--- 測試向左亮燈 (select = 1) ---");
        repeat (4) begin
            // 把計數器直接跳到快滿一秒，省去等待 5000 萬個 clock
            uut.cont = 26'd49_999_998;
            @(posedge clock); // 計數到 49,999,999
            @(posedge clock); // 觸發 秒數到，out 更新
            #1; // 稍等暫存器穩定輸出
            $display("[%0t ns] 向左移動 -> out: %b", $time, out);
        end

        // 測試 3: select = 0 (向右亮燈：0001 -> 1000 -> 0100 -> 0010 -> 0001)
        $display("\n--- 測試向右亮燈 (select = 0) ---");
        select = 0;
        repeat (4) begin
            uut.cont = 26'd49_999_998;
            @(posedge clock); // 計數到 49,999,999
            @(posedge clock); // 觸發 秒數到，out 更新
            #1;
            $display("[%0t ns] 向右移動 -> out: %b", $time, out);
        end

        // 測試 4: 運作中按下非同步 Reset
        $display("\n--- 測試運作中按下 Reset ---");
        reset = 0;
        #15;
        $display("[%0t ns] 運作中按下 Reset -> out: %b (預期: 0001)", $time, out);

        #50;
        $display("\n========================================");
        $display("所有測試完成！");
        $display("========================================");
        $finish;
    end

endmodule
