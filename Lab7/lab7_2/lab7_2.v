// Lab7-2 WIFI 密碼設置
// IDLE -0x12-> START -0x18-> SET -0x18-> SAVE -A(0x0F)-> CONNECT -0x18-> RESULT
//      RESULT -C(0x10)-> CLEAN -0x18-> CONNECT；CLEAN -B(0x13)-> DONE
//
// SW[6:3] SRAM 位址(WIFI 編號)   SW[1] 1:讀 / 0:寫   SW[0] CE_N (0 致能)
// 寫入步驟 (SET 狀態)：輸入 8 個數字 -> SW[1]=0 -> SW[0]=0 寫入 -> SW[0]=1 -> 才換下一個位址
module lab7_2(
    input         clk,
    input         rst,
    input         IRDA_RXD,
    input  [6:0]  SW,               // SW[2] 沒有使用
    output [6:0]  LEDR,
    inout  [7:0]  LCD_DATA,
    output        LCD_EN, LCD_RW, LCD_RS,
    output [19:0] SRAM_ADDR,
    inout  [15:0] SRAM_DQ,
    output        SRAM_CE_N, SRAM_WE_N, SRAM_OE_N, SRAM_LB_N, SRAM_UB_N
);
    // ---------------- IR 接收 (老師提供的模組) ----------------
    wire        IR_READY;
    wire [31:0] IR_DATA;
    IR_RECEIVE IR(.iCLK(clk), .iRST_n(rst), .iIRDA(IRDA_RXD),
                  .oDATA_READY(IR_READY), .oDATA(IR_DATA));

    // IR_READY 的負緣 = 一筆新按鍵；轉成一個 clock 的脈波，讓整個設計只用一個時脈
    reg  ready_d;
    wire ir_press = ready_d & ~IR_READY;
    wire [7:0] key_code = IR_DATA[23:16];
    always @(posedge clk or negedge rst) begin
        if (!rst) ready_d <= 1'b0;
        else      ready_d <= IR_READY;
    end

    // ---------------- LCD 顯示 (老師提供的模組) ----------------
    reg [127:0] lcd_line1, lcd_line2;
    LCD u_LCD(.clock(clk), .reset(rst),
              .LCD_DATA(LCD_DATA), .LCD_EN(LCD_EN), .LCD_RW(LCD_RW), .LCD_RS(LCD_RS),
              .lcd_line1(lcd_line1), .lcd_line2(lcd_line2));

    localparam KEY_POWER = 8'h12, KEY_NEXT = 8'h18,
               KEY_A = 8'h0F, KEY_B = 8'h13, KEY_C = 8'h10;

    localparam IDLE = 3'd0, START = 3'd1, SET = 3'd2, SAVE = 3'd3,
               CONNECT = 3'd4, RESULT = 3'd5, CLEAN = 3'd6, DONE = 3'd7;

    reg [2:0]  state, next_state;
    reg [15:0] code;            // 目前輸入的 8 個數字，每個 2 bits，[15:14] 是第 1 個
    reg [2:0]  pos;             // 下一個要寫入的位置；第 9 個數自然回到位置 0
    reg        full;            // 至少輸入過一組 (8 個)

    wire is_digit = (key_code <= 8'h03);

    // ---------------- 狀態機 ----------------
    always @(posedge clk or negedge rst) begin
        if (!rst) state <= IDLE;
        else      state <= next_state;
    end

    always @(*) begin
        next_state = state;
        if (ir_press) begin
            case (state)
                IDLE:    if (key_code == KEY_POWER)        next_state = START;
                START:   if (key_code == KEY_NEXT)         next_state = SET;
                SET:     if (key_code == KEY_NEXT && full) next_state = SAVE;
                SAVE:    if (key_code == KEY_A)            next_state = CONNECT;
                CONNECT: if (key_code == KEY_NEXT)         next_state = RESULT;
                RESULT:  if (key_code == KEY_C)            next_state = CLEAN;
                CLEAN: begin
                    if      (key_code == KEY_NEXT)         next_state = CONNECT;
                    else if (key_code == KEY_B)            next_state = DONE;
                end
                default: ;      // DONE 停住，等 reset
            endcase
        end
    end

    // ---------------- 輸入的數字 ----------------
    // SET 時是「要寫進 SRAM 的密碼」，CONNECT 時是「要拿來比對的密碼」；
    // 正確密碼只存在 SRAM，離開 SAVE 或進入 CLEAN 時這個暫存器就清掉
    wire clear_code = (state != next_state) &&
                      (next_state == SET || next_state == CONNECT || next_state == CLEAN);

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            code <= 16'd0;
            pos  <= 3'd0;
            full <= 1'b0;
        end
        else if (clear_code) begin
            code <= 16'd0;
            pos  <= 3'd0;
            full <= 1'b0;
        end
        else if (ir_press && is_digit && (state == SET || state == CONNECT)) begin
            code[(7 - pos) * 2 +: 2] <= key_code[1:0];
            pos <= pos + 1'b1;
            if (pos == 3'd7) full <= 1'b1;
        end
    end

    assign LEDR = {SW[6:3], pos};

    // ---------------- SRAM ----------------
    // 只有 SET 狀態、撥到寫入、而且已輸入滿 8 個數字才會寫；其他狀態一律維持讀取
    wire write_mode = (state == SET) && !SW[1] && full;

    assign SRAM_ADDR = {16'd0, SW[6:3]};
    assign SRAM_CE_N = SW[0];
    assign SRAM_WE_N = ~write_mode;
    assign SRAM_OE_N = write_mode;
    assign SRAM_LB_N = 1'b0;
    assign SRAM_UB_N = 1'b0;
    assign SRAM_DQ   = write_mode ? code : 16'hzzzz;

    // 讀出的資料；CE_N = 1 時匯流排沒人驅動，統一當成全 1 (解碼後顯示 33333333)
    reg [15:0] saved;
    always @(posedge clk or negedge rst) begin
        if (!rst)                         saved <= 16'hFFFF;
        else if (SRAM_CE_N || write_mode) saved <= 16'hFFFF;
        else                              saved <= SRAM_DQ;
    end

    wire match = full && !SRAM_CE_N && (code == saved);

    // ---------------- LCD ----------------
    wire [63:0] saved_text, code_text;
    digits_to_ascii u_saved(.data(saved), .count(4'd8), .text(saved_text));
    digits_to_ascii u_code (.data(code),  .count(full ? 4'd8 : {1'b0, pos}), .text(code_text));

    // WIFI 編號 0~15，靠左顯示
    wire [15:0] id_text = (SW[6:3] >= 10) ? {"1", 8'h30 + (SW[6:3] - 4'd10)}
                                          : {8'h30 + SW[6:3], " "};

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            lcd_line1 <= {16{" "}};
            lcd_line2 <= {16{" "}};
        end
        else begin
            lcd_line2 <= {16{" "}};
            case (state)
                START:   lcd_line1 <= "     START      ";
                SET: begin
                    lcd_line1 <= "SET PASSWORD    ";
                    lcd_line2 <= {"WIFI ", id_text, {9{" "}}};
                end
                SAVE: begin
                    lcd_line1 <= {"WIFI ", id_text, " IS SAVED"};
                    lcd_line2 <= {{8{" "}}, saved_text};
                end
                CONNECT: begin
                    lcd_line1 <= {"WIFI ", id_text, {9{" "}}};
                    lcd_line2 <= "YOUR PASSWORD   ";
                end
                RESULT: begin
                    lcd_line1 <= {match ? "SUCCESS " : "FAIL    ", saved_text};
                    lcd_line2 <= {{8{" "}}, code_text};
                end
                CLEAN:   lcd_line1 <= "CLEAN           ";
                DONE:    lcd_line1 <= "DONE            ";
                default: lcd_line1 <= {16{" "}};
            endcase
        end
    end
endmodule

// 8 個 2-bit 數字 -> 8 個 ASCII；只顯示前 count 個，其餘空白
module digits_to_ascii(
    input      [15:0] data,
    input      [3:0]  count,
    output reg [63:0] text
);
    integer i;
    always @(*) begin
        for (i = 0; i < 8; i = i + 1)
            text[(7 - i) * 8 +: 8] = (i < count) ? {6'b0011_00, data[(7 - i) * 2 +: 2]} : " ";
    end
endmodule
