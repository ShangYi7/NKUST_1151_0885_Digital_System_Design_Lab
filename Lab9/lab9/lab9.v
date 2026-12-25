// Lab9 小精靈
// START：小精靈在畫面中央，SW[1:0] 選時間 (10/30/60/90 秒)，KEY1 開始
// GAMING：IR 2 上、8 下、4 左、6 右；不按就維持原方向；穿牆；吃到食物 +1 分
// OVER：畫面停住，按 KEY0 (reset) 回到 START
//
// 想改玩法時，大多只要改 parameter / localparam (大小、速度、顏色、時間)
module lab9 #(
    parameter SEC_CNT  = 50_000_000,    // 1 秒
    parameter MOVE_CNT = 333_333,       // 每秒移動 150 個像素
    parameter DEB_CNT  = 500_000
)(
    input             clk, rst,
    input             KEY1,
    input      [1:0]  SW,
    input             IRDA_RXD,
    inout      [7:0]  LCD_DATA,
    output            LCD_EN, LCD_RW, LCD_RS,
    output            VGA_HS, VGA_VS,
    output            VGA_BLANK_N, VGA_CLOCK,
    output reg [7:0]  VGA_R, VGA_G, VGA_B
);
    // ---------------- VGA 時序 (老師提供的模組) ----------------
    wire        clk25M;
    wire [12:0] X, Y;
    VGA_Control u_VGA(.clk(clk), .rst(rst), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
                      .VGA_BLANK_N(VGA_BLANK_N), .VGA_CLOCK(VGA_CLOCK),
                      .clk25M(clk25M), .X(X), .Y(Y));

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
    reg [127:0] LCD_line1, LCD_line2;
    LCD u_LCD(.Clk(clk), .rst(rst),
              .LCD_DATA(LCD_DATA), .LCD_EN(LCD_EN), .LCD_RW(LCD_RW), .LCD_RS(LCD_RS),
              .LCD_line1(LCD_line1), .LCD_line2(LCD_line2));

    // ---------------- 24-bit LFSR 偽隨機亂數 (老師提供的寫法) ----------------
    reg [23:0] lfsr;
    always @(posedge clk or negedge rst) begin
        if (!rst) lfsr <= 24'd1;
        else      lfsr <= {lfsr[22:0], lfsr[0] ^ lfsr[17] ^ lfsr[22] ^ lfsr[23]};
    end

    wire start;
    key_press #(.LIMIT(DEB_CNT)) u_key1(.clk(clk), .rst(rst), .key(KEY1), .pressed(start));

    localparam P_SIZE = 20, F_SIZE = 10;                        // 小精靈 / 食物邊長
    localparam P_XMAX = 640 - P_SIZE, P_YMAX = 480 - P_SIZE;    // 左上角座標的最大值
    localparam F_XMAX = 640 - F_SIZE, F_YMAX = 480 - F_SIZE;
    localparam [23:0] P_COLOR = 24'hFF0000, F_COLOR = 24'h00FF00, BG_COLOR = 24'h000000;

    localparam START = 2'd0, GAMING = 2'd1, OVER = 2'd2;
    localparam STOP = 3'd0, UP = 3'd1, DOWN = 3'd2, LEFT = 3'd3, RIGHT = 3'd4;

    reg [1:0]  state;
    reg [6:0]  time_left;
    reg [6:0]  point;
    reg [25:0] sec_cnt;
    reg [19:0] move_cnt;
    reg [2:0]  dir;
    reg [9:0]  px, py;          // 小精靈左上角
    reg [9:0]  fx, fy;          // 食物左上角
    reg        food_on;         // 0: 食物已被吃掉，正在找新位置

    reg [6:0] time_set;
    always @(*) begin
        case (SW)
            2'b00:   time_set = 7'd10;
            2'b01:   time_set = 7'd30;
            2'b10:   time_set = 7'd60;
            default: time_set = 7'd90;
        endcase
    end

    // 把亂數折到畫面範圍內
    wire [9:0] rx = lfsr[9:0];
    wire [9:0] ry = {1'b0, lfsr[18:10]};
    wire [9:0] new_fx = (rx > F_XMAX) ? rx - F_XMAX : rx;
    wire [9:0] new_fy = (ry > F_YMAX) ? ry - F_YMAX : ry;

    // 兩個方塊重疊判斷
    wire eat = food_on && (px < fx + F_SIZE) && (fx < px + P_SIZE)
                       && (py < fy + F_SIZE) && (fy < py + P_SIZE);
    // 新食物不能直接生在小精靈身上，否則會立刻多得一分
    wire new_overlap = (px < new_fx + F_SIZE) && (new_fx < px + P_SIZE)
                    && (py < new_fy + F_SIZE) && (new_fy < py + P_SIZE);

    wire sec_tick  = (sec_cnt  >= SEC_CNT  - 1);
    wire move_tick = (move_cnt >= MOVE_CNT - 1);

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            state     <= START;
            time_left <= 7'd10;
            point     <= 0;
            sec_cnt   <= 0;
            move_cnt  <= 0;
            dir       <= STOP;
            px        <= P_XMAX / 2;
            py        <= P_YMAX / 2;
            fx        <= 0;
            fy        <= 0;
            food_on   <= 1'b0;
        end
        else begin
            case (state)
                START: begin
                    time_left <= time_set;
                    if (start) state <= GAMING;
                end

                GAMING: begin
                    // 倒數
                    sec_cnt <= sec_tick ? 26'd0 : sec_cnt + 1'b1;
                    if (sec_tick) begin
                        time_left <= time_left - 1'b1;
                        if (time_left == 1) state <= OVER;
                    end

                    // 方向
                    if (ir_press) begin
                        case (key_code)
                            8'h02:   dir <= UP;
                            8'h08:   dir <= DOWN;
                            8'h04:   dir <= LEFT;
                            8'h06:   dir <= RIGHT;
                            default: ;
                        endcase
                    end

                    // 移動；到牆邊就從另一邊出來
                    move_cnt <= move_tick ? 20'd0 : move_cnt + 1'b1;
                    if (move_tick) begin
                        case (dir)
                            UP:      py <= (py == 0)      ? P_YMAX : py - 1'b1;
                            DOWN:    py <= (py >= P_YMAX) ? 10'd0  : py + 1'b1;
                            LEFT:    px <= (px == 0)      ? P_XMAX : px - 1'b1;
                            RIGHT:   px <= (px >= P_XMAX) ? 10'd0  : px + 1'b1;
                            default: ;
                        endcase
                    end

                    // 食物
                    if (eat) begin
                        food_on <= 1'b0;
                        if (point < 99) point <= point + 1'b1;
                    end
                    else if (!food_on && !new_overlap) begin
                        fx      <= new_fx;
                        fy      <= new_fy;
                        food_on <= 1'b1;
                    end
                end

                default: ;          // OVER：全部停住，等 reset
            endcase
        end
    end

    // ---------------- LCD ----------------
    wire [7:0] t1 = 8'h30 + time_left / 10, t0 = 8'h30 + time_left % 10;
    wire [7:0] p1 = 8'h30 + point / 10,     p0 = 8'h30 + point % 10;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            LCD_line1 <= {16{" "}};
            LCD_line2 <= {16{" "}};
        end
        else begin
            case (state)
                START:   LCD_line1 <= "     START      ";
                GAMING:  LCD_line1 <= "     GAMING     ";
                default: LCD_line1 <= "   GAME OVER    ";
            endcase
            // NOTE: 投影片第 9 頁就是印 TIMR，照題目顯示；助教要 TIME 的話改這裡
            LCD_line2 <= {"TIMR:", t1, t0, " POINT:", p1, p0};
        end
    end

    // ---------------- VGA ----------------
    wire in_player = (X >= px) && (X < px + P_SIZE) && (Y >= py) && (Y < py + P_SIZE);
    wire in_food   = food_on && (X >= fx) && (X < fx + F_SIZE) && (Y >= fy) && (Y < fy + F_SIZE);

    always @(posedge clk25M) begin
        if (!rst)           {VGA_R, VGA_G, VGA_B} <= BG_COLOR;
        else if (in_player) {VGA_R, VGA_G, VGA_B} <= P_COLOR;
        else if (in_food)   {VGA_R, VGA_G, VGA_B} <= F_COLOR;
        else                {VGA_R, VGA_G, VGA_B} <= BG_COLOR;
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
