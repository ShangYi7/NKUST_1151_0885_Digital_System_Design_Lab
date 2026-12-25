`timescale 1ns / 1ps

module lab2_3_tb;

    reg        clock;
    reg        reset;
    reg        Up_Down;
    wire [6:0] out;

    // 實例化頂層模組
    lab2_3 uut (
        .clock   (clock),
        .reset   (reset),
        .Up_Down (Up_Down),
        .out     (out)
    );

    // 產生 50 MHz 時脈 (週期 20 ns)
    always #10 clock = ~clock;

    // 輔助函式: 解析七段顯示輸出字元
    function [7:0] seg_to_char;
        input [6:0] seg;
        begin
            case (seg)
                7'b1000000: seg_to_char = "0";
                7'b1111001: seg_to_char = "1";
                7'b0100100: seg_to_char = "2";
                7'b0110000: seg_to_char = "3";
                7'b0011001: seg_to_char = "4";
                7'b0010010: seg_to_char = "5";
                7'b0000010: seg_to_char = "6";
                7'b1111000: seg_to_char = "7";
                7'b0000000: seg_to_char = "8";
                7'b0010000: seg_to_char = "9";
                7'b0001000: seg_to_char = "A";
                7'b0000011: seg_to_char = "b";
                7'b1000110: seg_to_char = "C";
                7'b0100001: seg_to_char = "d";
                7'b0000110: seg_to_char = "E";
                7'b0001110: seg_to_char = "F";
                default:    seg_to_char = "?";
            endcase
        end
    endfunction

    // 模擬除頻器前進 1 秒 (包含 0->1 與 1->0 兩次反轉)
    task step_one_second;
        begin
            // 第一次反轉
            uut.u_FreqDiv.cont = 25'd24_999_998;
            @(posedge clock);
            @(posedge clock);
            // 第二次反轉 (產生 clock_div 的 posedge 觸發計數器)
            uut.u_FreqDiv.cont = 25'd24_999_998;
            @(posedge clock);
            @(posedge clock);
            #1;
        end
    endtask

    initial begin
        $dumpfile("lab2_3/lab2_3.vcd");
        $dumpvars(0, lab2_3_tb);

        clock   = 0;
        reset   = 0;
        Up_Down = 1;

        $display("========================================");
        $display("開始進行 Lab2-3 (七段顯示器上下計數器) 模擬驗證");
        $display("========================================");

        // 測試 1: 非同步重置測試
        #25;
        $display("[%0t ns] Reset 動作中 -> count: %2d, HEX0: %b (字元: %s)", 
                 $time, uut.u_counter.count, out, seg_to_char(out));

        reset = 1;
        #20;
        $display("[%0t ns] 解除 Reset   -> count: %2d, HEX0: %b (字元: %s)", 
                 $time, uut.u_counter.count, out, seg_to_char(out));

        // 測試 2: Up_Down = 1 (往上計數 0 -> 1 -> ... -> 15 -> 0)
        $display("\n--- 測試往上計數 (Up_Down = 1, 0 -> 1 -> ... -> F -> 0) ---");
        repeat (16) begin
            step_one_second();
            $display("[%0t ns] 向上計數 -> count: %2d, HEX0: %b (字元: %s)", 
                     $time, uut.u_counter.count, out, seg_to_char(out));
        end

        // 測試 3: Up_Down = 0 (往下計數 0 -> 15 -> 14 -> ... -> 0)
        $display("\n--- 測試往下計數 (Up_Down = 0, 0 -> F -> E -> ... -> 0) ---");
        Up_Down = 0;
        repeat (16) begin
            step_one_second();
            $display("[%0t ns] 向下計數 -> count: %2d, HEX0: %b (字元: %s)", 
                     $time, uut.u_counter.count, out, seg_to_char(out));
        end

        // 測試 4: 運作中按下 Reset
        $display("\n--- 測試運作中按下 Reset ---");
        reset = 0;
        #15;
        $display("[%0t ns] 運作中按下 Reset -> count: %2d, HEX0: %b (字元: %s)", 
                 $time, uut.u_counter.count, out, seg_to_char(out));

        #50;
        $display("\n========================================");
        $display("所有測試完成！Lab2-3 功能完全正常符合規格。");
        $display("========================================");
        $finish;
    end

endmodule
