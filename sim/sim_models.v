`timescale 1ns/1ps
// 模擬專用的「假硬體」，不可合成，也不要加進 Quartus 專案。
// testbench 會把 IR_RECEIVE 的時間門檻縮小 1000 倍，所以這裡的紅外線波形也同樣縮小。

// 紅外線遙控器 (NEC 格式)
module ir_remote(output reg ir);
    initial ir = 1'b1;
    task send(input [7:0] code);
        reg [31:0] d;
        integer    k;
        begin
            d = {~code, code, 16'h6B86};
            ir = 0; #9000;              // lead code 9ms -> 9us
            ir = 1; #4500;
            for (k = 0; k < 32; k = k + 1) begin
                ir = 0; #560;
                ir = 1; #(d[k] ? 1690 : 560);
            end
            ir = 0; #560;
            ir = 1; #8000;
        end
    endtask
endmodule

// HD44780 LCD：只解讀本課程 LCD.v 會送的指令，把畫面內容還原成兩列文字
module lcd_model(input EN, input RS, input RW, input [7:0] DATA,
                 output reg [127:0] line1, output reg [127:0] line2);
    reg [7:0] cgram [0:63];
    reg [6:0] addr;
    reg       cg;
    initial begin line1 = {16{" "}}; line2 = {16{" "}}; addr = 0; cg = 0; end
    always @(negedge EN) if (!RW) begin
        if (!RS) begin
            if (DATA[7])          begin addr = DATA[6:0]; cg = 0; end
            else if (DATA[6])     begin addr = DATA[5:0]; cg = 1; end
            else if (DATA == 8'h01) begin line1 = {16{" "}}; line2 = {16{" "}}; addr = 0; cg = 0; end
        end
        else begin
            if (cg)               cgram[addr[5:0]] = DATA;
            else if (addr < 16)   line1[(15 - addr) * 8 +: 8] = DATA;
            else if (addr >= 7'h40 && addr < 7'h50) line2[(15 - (addr - 7'h40)) * 8 +: 8] = DATA;
            addr = addr + 1'b1;
        end
    end
endmodule

// IS61WV102416 非同步 SRAM (只做 1024 筆)；寫入期間位址改變會記為錯誤
module sram_model(input [19:0] A, inout [15:0] DQ, input CE_N, WE_N, OE_N, LB_N, UB_N);
    reg [15:0] mem [0:1023];
    integer writes = 0, violations = 0, i;
    initial for (i = 0; i < 1024; i = i + 1) mem[i] = 16'hDEAD;
    wire        rd = !CE_N && !OE_N && WE_N;
    wire [15:0] q  = mem[A[9:0]];
    assign #10 DQ[7:0]  = (rd && !LB_N) ? q[7:0]  : 8'hzz;
    assign #10 DQ[15:8] = (rd && !UB_N) ? q[15:8] : 8'hzz;
    wire wr = !CE_N && !WE_N;
    reg [19:0] wa;
    always @(posedge wr) wa = A;
    always @(A) if (wr === 1'b1 && $time > 0 && A !== wa) violations = violations + 1;
    always @(negedge wr) begin
        if (!LB_N) mem[wa[9:0]][7:0]  = DQ[7:0];
        if (!UB_N) mem[wa[9:0]][15:8] = DQ[15:8];
        writes = writes + 1;
    end
endmodule

// VGA 螢幕：把一整張畫面存成 PPM 圖檔，並可查詢某個像素的顏色
module vga_monitor(input CLK, HS, VS, BLANK_N, input [7:0] R, G, B);
    reg [23:0] frame [0:640*480-1];
    integer x = 0, y = 0, frames = 0, f, k;
    reg     active = 0;
    always @(posedge CLK) begin
        if (BLANK_N === 1'b1) begin
            if (x < 640 && y < 480) frame[y * 640 + x] = {R, G, B};
            x = x + 1;
            active = 1;
        end
        else begin
            if (active) begin y = y + 1; active = 0; end
            x = 0;
        end
    end
    always @(negedge VS) begin y = 0; frames = frames + 1; end
    task wait_frame;            // 等到一張完整的新畫面
        begin @(negedge VS); @(negedge VS); #100; end
    endtask
    function [23:0] pixel(input integer px, input integer py);
        pixel = frame[py * 640 + px];
    endfunction
    task save(input [8*40-1:0] name);
        begin
            f = $fopen(name, "wb");
            $fwrite(f, "P3\n640 480\n255\n");
            for (k = 0; k < 640 * 480; k = k + 1)
                $fwrite(f, "%0d %0d %0d\n", frame[k][23:16], frame[k][15:8], frame[k][7:0]);
            $fclose(f);
        end
    endtask
endmodule
