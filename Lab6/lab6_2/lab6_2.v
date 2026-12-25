// Lab6-2 小小闖關遊戲
// reset -> 任意鍵顯示第一關 -> 0x16 開始 -> 到出口 SUCCESS -> 任意鍵顯示第二關
// -> 0x18 開始 -> 掉進裂縫 FAIL(任意鍵回第一關) / 到出口 SUCCESS -> 任意鍵 ENDGAME
// 移動：2 上、8 下、4 左、6 右
module lab6_2(
    input        clk,
    input        rst,
    input        IRDA_RXD,
    inout  [7:0] LCD_DATA,
    output       LCD_EN, LCD_RW, LCD_RS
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

    // 自定義字型的位址，圖形寫在 Custom_font_ROM.v
    localparam [7:0] MAN = 8'h00, EXIT = 8'h01, CRACK = 8'h02;

    // 地圖座標 {列, 行}：列 0 是上排、行 0 是最左邊
    localparam [4:0] MAN_POS  = {1'b0, 4'd15},
                     EXIT_POS = {1'b1, 4'd0},
                     CRACK1   = {1'b0, 4'd11},
                     CRACK2   = {1'b1, 4'd2};

    localparam WELCOME  = 4'd0,
               L1_READY = 4'd1, L1_PLAY = 4'd2, L1_PASS = 4'd3,
               L2_READY = 4'd4, L2_PLAY = 4'd5, L2_FAIL = 4'd6, L2_PASS = 4'd7,
               ENDGAME  = 4'd8;

    reg [3:0] state;
    reg       row;          // 小人的列
    reg [3:0] col;          // 小人的行

    // 移動後的位置；碰到牆壁(邊界)就留在原地
    reg       next_row;
    reg [3:0] next_col;
    always @(*) begin
        next_row = row;
        next_col = col;
        case (key_code)
            8'h02: next_row = 1'b0;
            8'h08: next_row = 1'b1;
            8'h04: if (col != 0)  next_col = col - 1'b1;
            8'h06: if (col != 15) next_col = col + 1'b1;
            default: ;
        endcase
    end
    wire [4:0] next_pos = {next_row, next_col};

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            state <= WELCOME;
            {row, col} <= MAN_POS;
        end
        else if (ir_press) begin
            case (state)
                WELCOME: state <= L1_READY;

                L1_READY: if (key_code == 8'h16) state <= L1_PLAY;
                L1_PLAY: begin
                    {row, col} <= next_pos;
                    if (next_pos == EXIT_POS) state <= L1_PASS;
                end
                L1_PASS: begin
                    state <= L2_READY;
                    {row, col} <= MAN_POS;
                end

                L2_READY: if (key_code == 8'h18) state <= L2_PLAY;
                L2_PLAY: begin
                    {row, col} <= next_pos;
                    if (next_pos == EXIT_POS)
                        state <= L2_PASS;
                    else if (next_pos == CRACK1 || next_pos == CRACK2)
                        state <= L2_FAIL;
                end
                L2_FAIL: begin
                    state <= L1_READY;
                    {row, col} <= MAN_POS;
                end
                L2_PASS: state <= ENDGAME;

                default: ;          // ENDGAME 停住，等 reset
            endcase
        end
    end

    // ---------------- 畫面 ----------------
    // 先畫地圖：map[i] 的 i = {列, 行}
    wire show_map  = (state == L1_READY) || (state == L1_PLAY) ||
                     (state == L2_READY) || (state == L2_PLAY);
    wire is_level2 = (state == L2_READY) || (state == L2_PLAY);

    reg [255:0] map;                // [255:128] 上排，[127:0] 下排
    integer i;
    always @(*) begin
        map = {32{" "}};
        for (i = 0; i < 32; i = i + 1) begin
            if (i == {row, col})
                map[(31 - i) * 8 +: 8] = MAN;
            else if (i == EXIT_POS)
                map[(31 - i) * 8 +: 8] = EXIT;
            else if (is_level2 && (i == CRACK1 || i == CRACK2))
                map[(31 - i) * 8 +: 8] = CRACK;
        end
    end

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            lcd_line1 <= {16{" "}};
            lcd_line2 <= {16{" "}};
        end
        else if (show_map)
            {lcd_line1, lcd_line2} <= map;
        else if (state == WELCOME) begin
            lcd_line1 <= {16{" "}};
            lcd_line2 <= {16{" "}};
        end
        else begin
            lcd_line1 <= {16{MAN}};         // 滿排小人
            case (state)
                L2_FAIL: lcd_line2 <= "      FAIL      ";
                ENDGAME: lcd_line2 <= "    ENDGAME     ";
                default: lcd_line2 <= "    SUCCESS     ";
            endcase
        end
    end
endmodule
