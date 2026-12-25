`timescale 1ns / 1ps

module lab4_1_tb;

    reg         clock;
    reg         reset;
    reg         key3;
    wire [17:0] ledr;
    wire [6:0]  hex0;

    // 縮小濾波門檻至 20 週期以加速模擬驗證
    localparam TB_DEBOUNCE = 20;

    lab4_1 #(
        .DEBOUNCE_LIMIT(TB_DEBOUNCE)
    ) uut (
        .clock(clock),
        .reset(reset),
        .key3(key3),
        .ledr(ledr),
        .hex0(hex0)
    );

    // 50 MHz 時脈生成 (週期 20ns)
    always #10 clock = ~clock;

    // 按鍵模擬任務 (包含彈跳噪訊與穩定持續)
    task press_key_with_bounce;
        integer i;
        begin
            $display("[TB] 模擬 KEY3 按下 (包含彈跳)...");
            // 按下過程彈跳 (週期小於 TB_DEBOUNCE，應被濾除)
            for (i = 0; i < 5; i = i + 1) begin
                key3 = 0; #(5 * 20);
                key3 = 1; #(5 * 20);
            end
            // 穩定按下 (維持大於 TB_DEBOUNCE 週期)
            key3 = 0;
            #( (TB_DEBOUNCE + 10) * 20 );

            $display("[TB] 模擬 KEY3 放開 (包含彈跳)...");
            // 放開過程彈跳
            for (i = 0; i < 5; i = i + 1) begin
                key3 = 1; #(5 * 20);
                key3 = 0; #(5 * 20);
            end
            // 穩定放開
            key3 = 1;
            #( (TB_DEBOUNCE + 10) * 20 );
        end
    endtask

    // 測試流程
    integer k;
    initial begin
        // 初始化訊號
        clock = 0;
        reset = 1;
        key3  = 1;

        #20;
        // 1. 執行重置動作 (KEY0 按下為 0)
        $display("[TB] 步驟 1: 測試 Reset 動作 (KEY0 按下)...");
        reset = 0;
        #100;
        reset = 1;
        #100;

        if (ledr !== 18'b00_0000_0000_0000_0001 || hex0 !== 7'b100_0000) begin
            $display("[ERROR] Reset 失敗! ledr = %b, hex0 = %b", ledr, hex0);
            $finish;
        end else begin
            $display("[PASS] Reset 成功: LEDR 只亮最右邊第一顆 (LEDR[0]=1), 七段顯示器顯示 0");
        end

        // 2. 測試純彈跳噪訊 (持續時間小於門檻，不應觸發計數)
        $display("[TB] 步驟 2: 測試未達門檻之彈跳雜訊濾除...");
        for (k = 0; k < 10; k = k + 1) begin
            key3 = 0; #(8 * 20); // 8 週期 < 20
            key3 = 1; #(8 * 20);
        end
        #200;
        if (ledr !== 18'b00_0000_0000_0000_0001 || hex0 !== 7'b100_0000) begin
            $display("[ERROR] 濾波失敗! 雜訊誤觸發位移! ledr = %b, hex0 = %b", ledr, hex0);
            $finish;
        end else begin
            $display("[PASS] 濾波成功: 雜訊被完整忽略，LEDR 與 HEX0 保持不變");
        end

        // 3. 連續按下 18 次，驗證 LEDR 0~17 循環 與 HEX0 0~15 循環
        $display("[TB] 步驟 3: 連續按下 KEY3 18 次驗證位移與計數...");
        for (k = 1; k <= 18; k = k + 1) begin
            press_key_with_bounce();
            $display("[TB] 第 %0d 次按鍵 -> LEDR = %b (bit %0d=1), HEX0 = %b", 
                     k, ledr, (k % 18), hex0);

            // 檢查 LEDR 位移 (k % 18)
            if (ledr !== (18'd1 << (k % 18))) begin
                $display("[ERROR] LEDR 位移不符預期! 預期 bit %0d, 實際: %b", (k % 18), ledr);
                $finish;
            end

            // 檢查第 16 次按鍵 (HEX0 應該從 15/F 回到 0)
            if (k == 16) begin
                if (hex0 !== 7'b100_0000) begin
                    $display("[ERROR] 第 16 次按鍵七段顯示器未回到 0! hex0 = %b", hex0);
                    $finish;
                end else begin
                    $display("[PASS] 七段顯示器成功由 F (15) 循環回 0!");
                end
            end

            // 檢查第 18 次按鍵 (LEDR 應該從 17 回到 0)
            if (k == 18) begin
                if (ledr !== 18'b00_0000_0000_0000_0001) begin
                    $display("[ERROR] 第 18 次按鍵 LEDR 未回到 LEDR[0]! ledr = %b", ledr);
                    $finish;
                end else begin
                    $display("[PASS] LEDR[17]==1 時按下 KEY3，成功循環回到 LEDR[0]==1!");
                end
            end
        end

        $display("==================================================");
        $display("所有測試全部通過 (ALL TESTS PASSED SUCCESSFULLY)!");
        $display("==================================================");
        $finish;
    end

endmodule

