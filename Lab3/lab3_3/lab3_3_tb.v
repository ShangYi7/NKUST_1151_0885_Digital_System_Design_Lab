`timescale 1ns / 1ps

module lab3_3_tb;
    reg        clock;
    reg        reset;
    wire       g;
    wire       y;
    wire       r;
    wire [6:0] out;

    // 實體化待測頂層模組
    lab3_3 u_dut (
        .clock (clock),
        .reset (reset),
        .g     (g),
        .y     (y),
        .r     (r),
        .out   (out)
    );

    // 產生模擬時脈 (週期 20ns = 50MHz)
    always #10 clock = ~clock;

    // 七段顯示器 Active Low (共陽極) 對照函式
    function [6:0] get_seg7;
        input [3:0] val;
        case (val)
            4'h0: get_seg7 = 7'b100_0000; // 0
            4'h1: get_seg7 = 7'b111_1001; // 1
            4'h2: get_seg7 = 7'b010_0100; // 2
            4'h3: get_seg7 = 7'b011_0000; // 3
            4'h4: get_seg7 = 7'b001_1001; // 4
            4'h5: get_seg7 = 7'b001_0010; // 5
            4'h6: get_seg7 = 7'b000_0010; // 6
            4'h7: get_seg7 = 7'b111_1000; // 7
            4'h8: get_seg7 = 7'b000_0000; // 8
            4'h9: get_seg7 = 7'b001_0000; // 9
            4'hA: get_seg7 = 7'b000_1000; // A (10)
            4'hB: get_seg7 = 7'b000_0011; // b (11)
            4'hC: get_seg7 = 7'b100_0110; // C (12)
            4'hD: get_seg7 = 7'b010_0001; // d (13)
            4'hE: get_seg7 = 7'b000_0110; // E (14)
            4'hF: get_seg7 = 7'b000_1110; // F (15)
            default: get_seg7 = 7'b111_1111; // 全滅
        endcase
    endfunction

    integer error_cnt = 0;
    integer i;

    // 檢查驗證 Task
    task verify_light;
        input        exp_g;
        input        exp_y;
        input        exp_r;
        input [3:0]  exp_cnt;
        input [8*30:1] desc;
        begin
            #1; // 等待組合邏輯穩定
            if (g !== exp_g || y !== exp_y || r !== exp_r || 
                u_dut.u_traffic_light_controller.conts !== exp_cnt || 
                out !== get_seg7(exp_cnt)) begin
                $display("[FAIL] 時間 %0t ns | %s", $time, desc);
                $display("       預期: G=%b Y=%b R=%b, Count=%0d (七段碼=%b)", 
                         exp_g, exp_y, exp_r, exp_cnt, get_seg7(exp_cnt));
                $display("       實際: G=%b Y=%b R=%b, Count=%0d (七段碼=%b)", 
                         g, y, r, u_dut.u_traffic_light_controller.conts, out);
                error_cnt = error_cnt + 1;
            end else begin
                $display("[PASS] 時間 %0t ns | %s | G=%b Y=%b R=%b, Count=%2d (HEX=%h)", 
                         $time, desc, g, y, r, exp_cnt, exp_cnt);
            end
        end
    endtask

    initial begin
        $dumpfile("lab3_3_sim.vcd");
        $dumpvars(0, lab3_3_tb);

        clock = 0;
        reset = 0; // 低位準重置

        // 旁路 50MHz 除頻器，直接以 clock 作為 1Hz 觸發訊號進行加速驗證
        force u_dut.clock_div = clock;

        $display("==================================================================");
        $display(">> 開始進行 Lab3-3 紅綠燈系統與七段顯示器自動化驗證 <<");
        $display("==================================================================");

        // -------------------------------------------------------------
        // 項目 1: 重置狀態測試 (SW0 = 0)
        // -------------------------------------------------------------
        #25;
        verify_light(1'b1, 1'b0, 1'b0, 4'd15, "非同步重置檢查 (預設綠燈, 倒數15)");

        // 負緣釋放重置訊號
        @(negedge clock);
        reset = 1;

        // -------------------------------------------------------------
        // 項目 2: 綠燈 15 秒倒數測試 (15 -> 0)
        // -------------------------------------------------------------
        $display("\n--- [階段 1] 綠燈倒數 (15 -> 0) ---");
        for (i = 14; i >= 0; i = i - 1) begin
            @(posedge clock);
            verify_light(1'b1, 1'b0, 1'b0, i[3:0], "綠燈倒數計時中");
        end

        // -------------------------------------------------------------
        // 項目 3: 轉移至黃燈並進行 5 秒倒數測試 (5 -> 0)
        // -------------------------------------------------------------
        $display("\n--- [階段 2] 綠燈結束，切換至黃燈倒數 (5 -> 0) ---");
        @(posedge clock);
        verify_light(1'b0, 1'b1, 1'b0, 4'd5, "切換至黃燈，初始值載入 5");

        for (i = 4; i >= 0; i = i - 1) begin
            @(posedge clock);
            verify_light(1'b0, 1'b1, 1'b0, i[3:0], "黃燈倒數計時中");
        end

        // -------------------------------------------------------------
        // 項目 4: 轉移至紅燈並進行 10 秒倒數測試 (10 -> 0)
        // -------------------------------------------------------------
        $display("\n--- [階段 3] 黃燈結束，切換至紅燈倒數 (10 -> 0) ---");
        @(posedge clock);
        verify_light(1'b0, 1'b0, 1'b1, 4'd10, "切換至紅燈，初始值載入 10");

        for (i = 9; i >= 0; i = i - 1) begin
            @(posedge clock);
            verify_light(1'b0, 1'b0, 1'b1, i[3:0], "紅燈倒數計時中");
        end

        // -------------------------------------------------------------
        // 項目 5: 紅燈結束循環回綠燈測試 (載入 15)
        // -------------------------------------------------------------
        $display("\n--- [階段 4] 紅燈結束，循環回到綠燈 (載入 15) ---");
        @(posedge clock);
        verify_light(1'b1, 1'b0, 1'b0, 4'd15, "循環回綠燈，載入初始值 15");

        // -------------------------------------------------------------
        // 項目 6: 突發非同步重置測試 (在計時途中觸發 reset=0)
        // -------------------------------------------------------------
        $display("\n--- [階段 5] 突發非同步重置檢查 (在運作中拉低 reset) ---");
        @(posedge clock); // 綠燈數到 14
        #5;
        reset = 0; // 非同步重置觸發
        #2;
        verify_light(1'b1, 1'b0, 1'b0, 4'd15, "突發非同步重置 (即時回到綠燈15)");

        #20;
        reset = 1;
        #10;

        // 測試結果結算
        $display("\n==================================================================");
        if (error_cnt == 0) begin
            $display(">> 恭喜！Lab3-3 所有紅綠燈與倒數測試全數通過！ (ALL TESTS PASSED) <<");
        end else begin
            $display(">> 測試失敗，共計 %0d 項錯誤，請檢查波形與邏輯！ <<", error_cnt);
        end
        $display("==================================================================");

        $finish;
    end

endmodule

