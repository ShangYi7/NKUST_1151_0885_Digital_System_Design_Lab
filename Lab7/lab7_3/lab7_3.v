// Lab7-3 成績排序 (氣泡排序，由大到小；8 筆成績全部放在 SRAM 位址 0~7)
// SW[6:0] 成績   KEY1 確認輸入   KEY3 開始排序   KEY2 顯示下一名   KEY0 reset
module lab7_3 #(
    parameter DEB_CNT = 500_000
)(
    input             clk,
    input             rst,
    input             KEY1, KEY2, KEY3,
    input      [6:0]  SW,
    output     [2:0]  LEDG,
    output reg [6:0]  HEX7, HEX6,
    inout      [7:0]  LCD_DATA,
    output            LCD_EN, LCD_RW, LCD_RS,
    output reg [19:0] SRAM_ADDR,
    inout      [15:0] SRAM_DQ,
    output reg        SRAM_CE_N, SRAM_WE_N,
    output            SRAM_OE_N, SRAM_LB_N, SRAM_UB_N
);
    // ---------------- LCD 顯示 (老師提供的模組) ----------------
    reg [127:0] lcd_line1, lcd_line2;
    LCD u_LCD(.clock(clk), .reset(rst),
              .LCD_DATA(LCD_DATA), .LCD_EN(LCD_EN), .LCD_RW(LCD_RW), .LCD_RS(LCD_RS),
              .lcd_line1(lcd_line1), .lcd_line2(lcd_line2));

    wire enter, next_rank, start_sort;
    key_press #(.LIMIT(DEB_CNT)) u_key1(.clk(clk), .rst(rst), .key(KEY1), .pressed(enter));
    key_press #(.LIMIT(DEB_CNT)) u_key2(.clk(clk), .rst(rst), .key(KEY2), .pressed(next_rank));
    key_press #(.LIMIT(DEB_CNT)) u_key3(.clk(clk), .rst(rst), .key(KEY3), .pressed(start_sort));

    // 每次讀寫分兩步：*_SETUP 時 CE_N=1 先把位址/資料設好，下一個 clock 才 CE_N=0。
    // 寫入後多一個 *_HOLD (CE_N=1、位址不變)，避免位址和 CE_N 同時變化而寫到別的位址
    // 讀取時 CE_N=0 維持兩個 clock (*_WAIT)：SRAM 要 10ns，加上腳位來回延遲，只給 20ns 太緊
    localparam INPUT_NUMBER  = 5'd0,  INPUT_SETUP   = 5'd1,
               INPUT_WRITE   = 5'd2,  INPUT_HOLD    = 5'd3,
               READ_A_SETUP  = 5'd4,  READ_A_WAIT   = 5'd5,  READ_A = 5'd6,
               READ_B_SETUP  = 5'd7,  READ_B_WAIT   = 5'd8,  READ_B = 5'd9,
               COMPARE       = 5'd10,
               WRITE_A_SETUP = 5'd11, WRITE_A       = 5'd12, WRITE_A_HOLD = 5'd13,
               WRITE_B_SETUP = 5'd14, WRITE_B       = 5'd15,
               NEXT          = 5'd16,
               FINISH        = 5'd17;

    reg [4:0]  FSM_cs, FSM_ns;
    reg [2:0]  wr_ptr;          // 下一筆要寫的位址
    reg        full;            // 已輸入滿 8 筆
    reg [2:0]  i, round;        // 正在比第 i 與 i+1 筆；第幾輪
    reg [2:0]  rank;            // FINISH 顯示第幾名 (0 = 第一名)
    reg [15:0] A, B;            // 只暫存正在比對的兩筆
    reg [15:0] wdata;

    wire sw_ok      = (SW <= 7'd99);
    wire round_end  = (i == 3'd6 - round);          // 每輪結束最小值沉到底，下一輪少比一次
    wire sort_done  = round_end && (round == 3'd6);

    // ---------------- 狀態機 ----------------
    always @(posedge clk or negedge rst) begin
        if (!rst) FSM_cs <= INPUT_NUMBER;
        else      FSM_cs <= FSM_ns;
    end

    always @(*) begin
        case (FSM_cs)
            INPUT_NUMBER: begin
                if (enter && sw_ok)          FSM_ns = INPUT_SETUP;
                else if (start_sort && full) FSM_ns = READ_A_SETUP;
                else                         FSM_ns = INPUT_NUMBER;
            end
            INPUT_SETUP:   FSM_ns = INPUT_WRITE;
            INPUT_WRITE:   FSM_ns = INPUT_HOLD;
            INPUT_HOLD:    FSM_ns = INPUT_NUMBER;
            READ_A_SETUP:  FSM_ns = READ_A_WAIT;
            READ_A_WAIT:   FSM_ns = READ_A;
            READ_A:        FSM_ns = READ_B_SETUP;
            READ_B_SETUP:  FSM_ns = READ_B_WAIT;
            READ_B_WAIT:   FSM_ns = READ_B;
            READ_B:        FSM_ns = COMPARE;
            COMPARE:       FSM_ns = (A < B) ? WRITE_A_SETUP : NEXT;
            WRITE_A_SETUP: FSM_ns = WRITE_A;
            WRITE_A:       FSM_ns = WRITE_A_HOLD;
            WRITE_A_HOLD:  FSM_ns = WRITE_B_SETUP;
            WRITE_B_SETUP: FSM_ns = WRITE_B;
            WRITE_B:       FSM_ns = NEXT;           // NEXT 的 CE_N=1、位址不變，等於 HOLD
            NEXT:          FSM_ns = sort_done ? FINISH : READ_A_SETUP;
            default:       FSM_ns = FINISH;
        endcase
    end

    // ---------------- SRAM 控制 ----------------
    // 依「下一個狀態」更新暫存器輸出，這樣輸出和狀態同時改變，而且沒有毛刺
    assign SRAM_OE_N = ~SRAM_WE_N;
    assign SRAM_LB_N = 1'b0;
    assign SRAM_UB_N = 1'b0;
    assign SRAM_DQ   = SRAM_WE_N ? 16'hzzzz : wdata;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            SRAM_CE_N <= 1'b1;
            SRAM_WE_N <= 1'b1;
            SRAM_ADDR <= 20'd0;
            wdata     <= 16'd0;
        end
        else begin
            SRAM_CE_N <= 1'b1;
            case (FSM_ns)
                INPUT_SETUP: begin
                    SRAM_WE_N <= 1'b0;
                    SRAM_ADDR <= wr_ptr;
                    wdata     <= SW;
                end
                READ_A_SETUP: begin
                    SRAM_WE_N <= 1'b1;
                    // NEXT 這個 clock 才更新 i，所以位址要自己先算好
                    if (FSM_cs == NEXT) SRAM_ADDR <= round_end ? 20'd0 : i + 1'b1;
                    else                SRAM_ADDR <= 20'd0;
                end
                READ_B_SETUP: SRAM_ADDR <= i + 1'b1;
                WRITE_A_SETUP: begin                // 較大的 B 放到前面
                    SRAM_WE_N <= 1'b0;
                    SRAM_ADDR <= i;
                    wdata     <= B;
                end
                WRITE_B_SETUP: begin
                    SRAM_ADDR <= i + 1'b1;
                    wdata     <= A;
                end
                INPUT_WRITE, READ_A_WAIT, READ_A, READ_B_WAIT, READ_B, WRITE_A, WRITE_B:
                    SRAM_CE_N <= 1'b0;
                FINISH: begin                       // 持續讀出目前名次
                    SRAM_WE_N <= 1'b1;
                    SRAM_CE_N <= (FSM_cs != FINISH);
                    SRAM_ADDR <= rank;
                end
                default: ;
            endcase
        end
    end

    // ---------------- 資料 ----------------
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            wr_ptr <= 0;
            full   <= 1'b0;
            i      <= 0;
            round  <= 0;
            rank   <= 0;
            A      <= 0;
            B      <= 0;
        end
        else begin
            case (FSM_cs)
                INPUT_HOLD: begin
                    wr_ptr <= wr_ptr + 1'b1;        // 3 bits，第 9 筆自然回到位址 0
                    if (wr_ptr == 3'd7) full <= 1'b1;
                end
                READ_A: A <= SRAM_DQ;
                READ_B: B <= SRAM_DQ;
                NEXT: begin
                    if (round_end) begin
                        i     <= 0;
                        round <= round + 1'b1;
                    end
                    else
                        i <= i + 1'b1;
                end
                FINISH: begin
                    if (next_rank) rank <= rank + 1'b1;   // 第 8 名之後回到第 1 名
                    if (!SRAM_CE_N) A <= SRAM_DQ;         // 顯示用
                end
                default: ;
            endcase
        end
    end

    assign LEDG = wr_ptr;

    // ---------------- 七段顯示器 ----------------
    localparam [6:0] DASH = 7'b011_1111, SEG_E = 7'b000_0110;
    wire [6:0] seg_tens, seg_ones;
    wire [3:0] tens = SW / 7'd10;
    wire [3:0] ones = SW % 7'd10;
    wire       inputting = (FSM_cs <= INPUT_HOLD);
    SevenDisplay u_tens(.count(tens), .out(seg_tens));
    SevenDisplay u_ones(.count(ones), .out(seg_ones));

    always @(*) begin
        if (!inputting)  {HEX7, HEX6} = {DASH, DASH};       // 其他狀態顯示 --
        else if (!sw_ok) {HEX7, HEX6} = {SEG_E, SEG_E};     // 超過 99 顯示 EE，不能寫入
        else             {HEX7, HEX6} = {seg_tens, seg_ones};
    end

    // ---------------- LCD ----------------
    wire [6:0] score    = A[6:0];
    wire [7:0] tens_txt = 8'h30 + score / 7'd10;
    wire [7:0] ones_txt = 8'h30 + score % 7'd10;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            lcd_line1 <= {16{" "}};
            lcd_line2 <= {16{" "}};
        end
        else begin
            lcd_line2 <= {16{" "}};
            if (inputting)
                lcd_line1 <= "  INPUT NUMBER  ";
            else if (FSM_cs == FINISH) begin
                lcd_line1 <= {"RANK ", 8'h31 + rank, {10{" "}}};
                lcd_line2 <= (score >= 10) ? {tens_txt, ones_txt, {14{" "}}}
                                           : {ones_txt, {15{" "}}};
            end
            else
                lcd_line1 <= {16{" "}};
        end
    end
endmodule

// ----------------------------------------------------------------------------
// 按鍵除彈跳 + 按下脈波：KEY 按下為 0；穩定 LIMIT 個 clock 後 pressed 只亮一個 clock
// ----------------------------------------------------------------------------
module key_press #(parameter LIMIT = 500_000)(   // 500,000 / 50MHz = 10ms
    input      clk,
    input      rst,
    input      key,
    output reg pressed
);
    reg        s0, s1;        // 兩級同步，避免非同步按鍵造成 metastability
    reg        key_clk;       // 除彈跳後的穩定值
    reg [19:0] counter;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            s0      <= 1'b1;
            s1      <= 1'b1;
            key_clk <= 1'b1;
            counter <= 0;
            pressed <= 1'b0;
        end
        else begin
            s0      <= key;
            s1      <= s0;
            pressed <= 1'b0;
            if (key_clk ^ s1) begin
                if (counter >= LIMIT) begin
                    key_clk <= s1;
                    counter <= 0;
                    pressed <= ~s1;       // 1 -> 0 才算「按下」
                end
                else
                    counter <= counter + 1'b1;
            end
            else
                counter <= 0;
        end
    end
endmodule

// 七段顯示器解碼 (0 亮、1 暗，out[0]=a ... out[6]=g)
module SevenDisplay(
    input      [3:0] count,
    output reg [6:0] out
);
    always @(*) begin
        case (count)
            4'h0: out = 7'b100_0000;
            4'h1: out = 7'b111_1001;
            4'h2: out = 7'b010_0100;
            4'h3: out = 7'b011_0000;
            4'h4: out = 7'b001_1001;
            4'h5: out = 7'b001_0010;
            4'h6: out = 7'b000_0010;
            4'h7: out = 7'b111_1000;
            4'h8: out = 7'b000_0000;
            4'h9: out = 7'b001_0000;
            4'hA: out = 7'b000_1000;
            4'hB: out = 7'b000_0011;
            4'hC: out = 7'b100_0110;
            4'hD: out = 7'b010_0001;
            4'hE: out = 7'b000_0110;
            default: out = 7'b000_1110;
        endcase
    end
endmodule
