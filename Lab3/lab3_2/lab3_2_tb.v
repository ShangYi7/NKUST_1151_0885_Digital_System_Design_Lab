`timescale 1ns / 1ps

// ============================================================================
// 測試平台: lab3_2_tb
// 驗證目標: lab3_2 (10 進制計算機)
// 涵蓋項目:
//   1. 加法模式 (A + B) 包含投影片範例 (45 + 85 = 130) 及邊界數值
//   2. 減法模式 (A - B) 包含正數、負數 (20 - 80 = -60) 及零值
//   3. 乘法模式 (A * B) 包含投影片範例 (70 * 52 = 3640) 及最大值 (99 * 99)
//   4. 除法模式 (A / B) 包含正常除法 (80 / 8 = 10) 及除數為 0 之 UNdF
//   5. NAN 特殊輸入判定 (A 或 B 出現非 0~9 數值時輸出 " NAN")
//   6. HEX7~HEX4 輸入顯示 (含十六進制字元 C, A 等)
// ============================================================================

module lab3_2_tb;

    reg  [17:0] SW;
    wire [6:0]  HEX0, HEX1, HEX2, HEX3;
    wire [6:0]  HEX4, HEX5, HEX6, HEX7;

    // 實體化待測電路 (DUT)
    lab3_2 uut (
        .SW   (SW),
        .HEX0 (HEX0),
        .HEX1 (HEX1),
        .HEX2 (HEX2),
        .HEX3 (HEX3),
        .HEX4 (HEX4),
        .HEX5 (HEX5),
        .HEX6 (HEX6),
        .HEX7 (HEX7)
    );

    // 七段顯示器編碼常數 (供測試驗證比對)
    localparam SEG_0     = 7'b100_0000;
    localparam SEG_1     = 7'b111_1001;
    localparam SEG_2     = 7'b010_0100;
    localparam SEG_3     = 7'b011_0000;
    localparam SEG_4     = 7'b001_1001;
    localparam SEG_5     = 7'b001_0010;
    localparam SEG_6     = 7'b000_0010;
    localparam SEG_7     = 7'b111_1000;
    localparam SEG_8     = 7'b000_0000;
    localparam SEG_9     = 7'b001_0000;
    localparam SEG_A     = 7'b000_1000;
    localparam SEG_B     = 7'b000_0011;
    localparam SEG_C     = 7'b100_0110;
    localparam SEG_D     = 7'b010_0001;
    localparam SEG_E     = 7'b000_0110;
    localparam SEG_F     = 7'b000_1110;
    localparam SEG_BLANK = 7'b111_1111;
    localparam SEG_MINUS = 7'b011_1111;
    localparam SEG_N     = 7'b010_1011;
    localparam SEG_U     = 7'b100_0001;

    integer pass_count = 0;
    integer fail_count = 0;

    /**
     * 輔助任務: 產生 SW 輸入
     */
    task set_inputs(
        input [3:0] a_t,
        input [3:0] a_o,
        input [3:0] b_t,
        input [3:0] b_o,
        input [1:0] md
    );
        begin
            SW = {a_t, a_o, b_t, b_o, md};
            #10; // 等待組合邏輯傳遞完成
        end
    endtask

    /**
     * 輔助任務: 驗證答案顯示器 HEX3~HEX0
     */
    task check_ans(
        input [6:0] exp3,
        input [6:0] exp2,
        input [6:0] exp1,
        input [6:0] exp0,
        input [200:0] test_name
    );
        begin
            if (HEX3 === exp3 && HEX2 === exp2 && HEX1 === exp1 && HEX0 === exp0) begin
                $display("[PASS] %s: HEX3~HEX0 = %b %b %b %b", test_name, HEX3, HEX2, HEX1, HEX0);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] %s: Expected %b %b %b %b, got %b %b %b %b", 
                         test_name, exp3, exp2, exp1, exp0, HEX3, HEX2, HEX1, HEX0);
                fail_count = fail_count + 1;
            end
        end
    endtask

    /**
     * 輔助任務: 驗證輸入顯示器 HEX7~HEX4
     */
    task check_input_disp(
        input [6:0] exp7,
        input [6:0] exp6,
        input [6:0] exp5,
        input [6:0] exp4,
        input [200:0] test_name
    );
        begin
            if (HEX7 === exp7 && HEX6 === exp6 && HEX5 === exp5 && HEX4 === exp4) begin
                $display("[PASS] %s: HEX7~HEX4 = %b %b %b %b", test_name, HEX7, HEX6, HEX5, HEX4);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] %s: Expected %b %b %b %b, got %b %b %b %b", 
                         test_name, exp7, exp6, exp5, exp4, HEX7, HEX6, HEX5, HEX4);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("lab3_2_sim.vcd");
        $dumpvars(0, lab3_2_tb);

        $display("=================================================");
        $display("開始執行 lab3_2 (10 進制計算機) 自動化驗證");
        $display("=================================================");

        // --------------------------------------------------------------------
        // 測試 1: 加法模式 (mode = 2'b00)
        // --------------------------------------------------------------------
        // 投影片 p.12 範例: 45 + 85 = 130 -> 顯示 0130
        set_inputs(4'd4, 4'd5, 4'd8, 4'd5, 2'b00);
        check_input_disp(SEG_4, SEG_5, SEG_8, SEG_5, "Test 1.1: 輸入顯示 45 85");
        check_ans(SEG_0, SEG_1, SEG_3, SEG_0, "Test 1.2: 45 + 85 = 0130");

        // 零值相加: 00 + 00 = 0000
        set_inputs(4'd0, 4'd0, 4'd0, 4'd0, 2'b00);
        check_ans(SEG_0, SEG_0, SEG_0, SEG_0, "Test 1.3: 00 + 00 = 0000");

        // 最大加法: 99 + 99 = 198 -> 顯示 0198
        set_inputs(4'd9, 4'd9, 4'd9, 4'd9, 2'b00);
        check_ans(SEG_0, SEG_1, SEG_9, SEG_8, "Test 1.4: 99 + 99 = 0198");

        // --------------------------------------------------------------------
        // 測試 2: 減法模式 (mode = 2'b01)
        // --------------------------------------------------------------------
        // 投影片 p.13 正數範例: 94 - 20 = 74 -> 顯示 0074
        set_inputs(4'd9, 4'd4, 4'd2, 4'd0, 2'b01);
        check_input_disp(SEG_9, SEG_4, SEG_2, SEG_0, "Test 2.1: 輸入顯示 94 20");
        check_ans(SEG_0, SEG_0, SEG_7, SEG_4, "Test 2.2: 94 - 20 = 0074");

        // 投影片 p.13 負數範例: 20 - 80 = -60 -> 顯示 -060
        set_inputs(4'd2, 4'd0, 4'd8, 4'd0, 2'b01);
        check_input_disp(SEG_2, SEG_0, SEG_8, SEG_0, "Test 2.3: 輸入顯示 20 80");
        check_ans(SEG_MINUS, SEG_0, SEG_6, SEG_0, "Test 2.4: 20 - 80 = -060");

        // 減法相等為零: 50 - 50 = 0 -> 顯示 0000
        set_inputs(4'd5, 4'd0, 4'd5, 4'd0, 2'b01);
        check_ans(SEG_0, SEG_0, SEG_0, SEG_0, "Test 2.5: 50 - 50 = 0000");

        // 最大負數: 00 - 99 = -99 -> 顯示 -099
        set_inputs(4'd0, 4'd0, 4'd9, 4'd9, 2'b01);
        check_ans(SEG_MINUS, SEG_0, SEG_9, SEG_9, "Test 2.6: 00 - 99 = -099");

        // --------------------------------------------------------------------
        // 測試 3: 乘法模式 (mode = 2'b10)
        // --------------------------------------------------------------------
        // 投影片 p.14 範例: 70 * 52 = 3640 -> 顯示 3640
        set_inputs(4'd7, 4'd0, 4'd5, 4'd2, 2'b10);
        check_input_disp(SEG_7, SEG_0, SEG_5, SEG_2, "Test 3.1: 輸入顯示 70 52");
        check_ans(SEG_3, SEG_6, SEG_4, SEG_0, "Test 3.2: 70 * 52 = 3640");

        // 最大乘法: 99 * 99 = 9801 -> 顯示 9801
        set_inputs(4'd9, 4'd9, 4'd9, 4'd9, 2'b10);
        check_ans(SEG_9, SEG_8, SEG_0, SEG_1, "Test 3.3: 99 * 99 = 9801");

        // 乘零: 15 * 00 = 0 -> 顯示 0000
        set_inputs(4'd1, 4'd5, 4'd0, 4'd0, 2'b10);
        check_ans(SEG_0, SEG_0, SEG_0, SEG_0, "Test 3.4: 15 * 00 = 0000");

        // --------------------------------------------------------------------
        // 測試 4: 除法模式 (mode = 2'b11)
        // --------------------------------------------------------------------
        // 投影片 p.15 範例: 80 / 08 = 10 -> 顯示 0010
        set_inputs(4'd8, 4'd0, 4'd0, 4'd8, 2'b11);
        check_input_disp(SEG_8, SEG_0, SEG_0, SEG_8, "Test 4.1: 輸入顯示 80 08");
        check_ans(SEG_0, SEG_0, SEG_1, SEG_0, "Test 4.2: 80 / 08 = 0010");

        // 投影片 p.15 範例: 80 / 00 = UNdF -> 顯示 UNdF
        set_inputs(4'd8, 4'd0, 4'd0, 4'd0, 2'b11);
        check_input_disp(SEG_8, SEG_0, SEG_0, SEG_0, "Test 4.3: 輸入顯示 80 00");
        check_ans(SEG_U, SEG_N, SEG_D, SEG_F, "Test 4.4: 80 / 00 = UNdF");

        // 整數除法捨去: 50 / 06 = 8 -> 顯示 0008
        set_inputs(4'd5, 4'd0, 4'd0, 4'd6, 2'b11);
        check_ans(SEG_0, SEG_0, SEG_0, SEG_8, "Test 4.5: 50 / 06 = 0008");

        // --------------------------------------------------------------------
        // 測試 5: 特殊異常 NAN 判定 (任一位數 > 9)
        // --------------------------------------------------------------------
        // 投影片 p.12 範例: A=45, B=C5 (mode=00) -> 顯示 " NAN"
        set_inputs(4'd4, 4'd5, 4'hC, 4'd5, 2'b00);
        check_input_disp(SEG_4, SEG_5, SEG_C, SEG_5, "Test 5.1: 輸入顯示 45 C5");
        check_ans(SEG_BLANK, SEG_N, SEG_A, SEG_N, "Test 5.2: 45 + C5 = NAN");

        // 投影片 p.13 範例: A=94, B=2A (mode=01) -> 顯示 " NAN"
        set_inputs(4'd9, 4'd4, 4'd2, 4'hA, 2'b01);
        check_input_disp(SEG_9, SEG_4, SEG_2, SEG_A, "Test 5.3: 輸入顯示 94 2A");
        check_ans(SEG_BLANK, SEG_N, SEG_A, SEG_N, "Test 5.4: 94 - 2A = NAN");

        // A 十位異常: A=F0, B=20 -> 顯示 " NAN"
        set_inputs(4'hF, 4'd0, 4'd2, 4'd0, 2'b10);
        check_ans(SEG_BLANK, SEG_N, SEG_A, SEG_N, "Test 5.5: F0 * 20 = NAN");

        // A 個位異常: A=0B, B=20 -> 顯示 " NAN"
        set_inputs(4'd0, 4'hB, 4'd2, 4'd0, 2'b10);
        check_ans(SEG_BLANK, SEG_N, SEG_A, SEG_N, "Test 5.6: 0B * 20 = NAN");

        // NAN 優先權高於除以 0: A=C0, B=00 (mode=11) -> 顯示 " NAN"
        set_inputs(4'hC, 4'd0, 4'd0, 4'd0, 2'b11);
        check_ans(SEG_BLANK, SEG_N, SEG_A, SEG_N, "Test 5.7: C0 / 00 (NAN 優先) = NAN");

        $display("=================================================");
        $display("測試統計: 通過 = %0d, 失敗 = %0d", pass_count, fail_count);
        $display("=================================================");

        if (fail_count == 0) begin
            $display(">>> ALL %0d TESTS PASSED! <<<", pass_count);
        end else begin
            $display(">>> SOME TESTS FAILED! <<<");
        end

        $finish;
    end

endmodule

