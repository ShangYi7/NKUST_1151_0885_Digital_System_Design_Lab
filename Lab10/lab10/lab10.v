// Lab10 打靶遊戲
// START：靶與準心在中央，SW[1:0] 選模式 (00 定靶、01 左右移動、10 彈跳、11 隨機出現)，KEY1 開始
// GAMING：IR 2 上、8 下、4 左、6 右移動準心，5 射擊；60 秒、10 發
// OVER：靶與準心回中央，KEY1 重新開始
//
// 想改玩法時，大多只要改 parameter / localparam (時間、發數、速度、顏色、分數)
module lab10 #(
    parameter SEC_CNT    = 50_000_000,   // 1 秒
    parameter MOVE_CNT   = 833_333,      // 靶每秒移動 60 步
    parameter FLASH_CNT  = 5_000_000,    // 擊中閃爍 0.1 秒
    parameter RANDOM_SEC = 4,            // 模式 4 每幾秒換位置
    parameter DEB_CNT    = 500_000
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

    localparam GAME_TIME = 60, GAME_SHOT = 10;
    localparam CX = 320, CY = 240;              // 畫面中央
    localparam R  = 70;                         // 靶的最外圈半徑
    localparam T_XMIN = R, T_XMAX = 639 - R;    // 靶心範圍，讓整個靶留在畫面內
    localparam T_YMIN = R, T_YMAX = 479 - R;
    // 每按一次移動 14 個像素：最遠只會差靶心 7*sqrt(2)=9.9，一定瞄得到半徑 10 的紅心
    localparam AIM_STEP = 14;
    localparam AIM_LEN  = 10;                   // 十字準心每邊長度

    localparam START = 2'd0, GAMING = 2'd1, OVER = 2'd2;
    localparam M_FIXED = 2'd0, M_LEFT_RIGHT = 2'd1, M_BOUNCE = 2'd2, M_RANDOM = 2'd3;

    reg [1:0]  state, mode;
    reg [5:0]  time_left;
    reg [3:0]  shots;
    reg [9:0]  score;               // 最高 10 發 x 100 = 1000
    reg [25:0] sec_cnt;
    reg [19:0] move_cnt;
    reg [2:0]  random_cnt;
    reg [22:0] flash_cnt;
    reg [9:0]  tx, ty;              // 靶心
    reg [9:0]  ax, ay;              // 準心
    reg        right, down;         // 靶的移動方向

    wire sec_tick  = (sec_cnt  >= SEC_CNT  - 1);
    wire move_tick = (move_cnt >= MOVE_CNT - 1);
    wire flashing  = (flash_cnt != 0);

    // 靶的亂數位置，折到 T_XMIN~T_XMAX、T_YMIN~T_YMAX
    wire [8:0] rx = lfsr[8:0], ry = lfsr[17:9];
    wire [9:0] rand_x = T_XMIN + ((rx > T_XMAX - T_XMIN) ? rx - (T_XMAX - T_XMIN) : rx);
    wire [9:0] rand_y = T_YMIN + ((ry > T_YMAX - T_YMIN) ? ry - (T_YMAX - T_YMIN) : ry);

    // ---------------- 射擊判定 ----------------
    // 分兩個 clock：先把準心到靶心的距離平方存起來，下一個 clock 再算分數
    wire fire = (state == GAMING) && ir_press && (key_code == 8'h05)
                && (shots != 0) && (time_left != 0);
    reg         fire_d;
    reg  [20:0] aim_d2;
    wire [9:0]  aim_dx = (ax > tx) ? ax - tx : tx - ax;
    wire [9:0]  aim_dy = (ay > ty) ? ay - ty : ty - ay;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            fire_d <= 1'b0;
            aim_d2 <= 0;
        end
        else begin
            fire_d <= fire;
            aim_d2 <= aim_dx * aim_dx + aim_dy * aim_dy;
        end
    end

    // 由內圈往外比較，0 分代表沒打中
    reg [6:0] gain;
    always @(*) begin
        if      (aim_d2 <= 10 * 10) gain = 7'd100;
        else if (aim_d2 <= 20 * 20) gain = 7'd50;
        else if (aim_d2 <= 30 * 30) gain = 7'd40;
        else if (aim_d2 <= 40 * 40) gain = 7'd30;
        else if (aim_d2 <= 50 * 50) gain = 7'd20;
        else if (aim_d2 <= 60 * 60) gain = 7'd10;
        else if (aim_d2 <= 70 * 70) gain = 7'd5;
        else                        gain = 7'd0;
    end

    // ---------------- 主狀態機 ----------------
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            state      <= START;
            mode       <= M_FIXED;
            time_left  <= GAME_TIME;
            shots      <= GAME_SHOT;
            score      <= 0;
            sec_cnt    <= 0;
            move_cnt   <= 0;
            random_cnt <= 0;
            flash_cnt  <= 0;
            tx <= CX;  ty <= CY;
            ax <= CX;  ay <= CY;
            right <= 1'b1;
            down  <= 1'b1;
        end
        else begin
            if (flashing) flash_cnt <= flash_cnt - 1'b1;

            case (state)
                START, OVER: begin
                    tx <= CX;  ty <= CY;
                    ax <= CX;  ay <= CY;
                    if (state == START) mode <= SW;
                    if (start) begin
                        state      <= GAMING;
                        mode       <= SW;
                        time_left  <= GAME_TIME;
                        shots      <= GAME_SHOT;
                        score      <= 0;
                        sec_cnt    <= 0;
                        move_cnt   <= 0;
                        random_cnt <= 0;
                        right      <= 1'b1;
                        down       <= 1'b1;
                        if (SW == M_RANDOM) begin       // 模式 4 一開始就隨機出現
                            tx <= rand_x;  ty <= rand_y;
                        end
                    end
                end

                GAMING: begin
                    // 倒數
                    sec_cnt <= sec_tick ? 26'd0 : sec_cnt + 1'b1;
                    if (sec_tick && time_left != 0) time_left <= time_left - 1'b1;

                    // 準心：超出畫面就停在邊緣
                    if (ir_press) begin
                        case (key_code)
                            8'h02:   ay <= (ay < AIM_STEP)       ? 10'd0   : ay - AIM_STEP;
                            8'h08:   ay <= (ay > 479 - AIM_STEP) ? 10'd479 : ay + AIM_STEP;
                            8'h04:   ax <= (ax < AIM_STEP)       ? 10'd0   : ax - AIM_STEP;
                            8'h06:   ax <= (ax > 639 - AIM_STEP) ? 10'd639 : ax + AIM_STEP;
                            default: ;
                        endcase
                    end

                    // 靶的移動
                    move_cnt <= move_tick ? 20'd0 : move_cnt + 1'b1;
                    case (mode)
                        M_LEFT_RIGHT: if (move_tick) begin
                            if (right) begin
                                if (tx >= T_XMAX - 2) right <= 1'b0;
                                else                  tx    <= tx + 10'd2;
                            end
                            else begin
                                if (tx <= T_XMIN + 2) right <= 1'b1;
                                else                  tx    <= tx - 10'd2;
                            end
                        end

                        M_BOUNCE: if (move_tick) begin      // 水平快、垂直慢，走斜線
                            if (right) begin
                                if (tx >= T_XMAX - 2) right <= 1'b0;
                                else                  tx    <= tx + 10'd2;
                            end
                            else begin
                                if (tx <= T_XMIN + 2) right <= 1'b1;
                                else                  tx    <= tx - 10'd2;
                            end
                            if (down) begin
                                if (ty >= T_YMAX)     down  <= 1'b0;
                                else                  ty    <= ty + 1'b1;
                            end
                            else begin
                                if (ty <= T_YMIN)     down  <= 1'b1;
                                else                  ty    <= ty - 1'b1;
                            end
                        end

                        M_RANDOM: begin
                            // 時間到就換位置；被打中則等閃完再換
                            if (flash_cnt == 1) begin
                                tx <= rand_x;  ty <= rand_y;
                                random_cnt <= 0;
                            end
                            else if (sec_tick) begin
                                if (random_cnt == RANDOM_SEC - 1) begin
                                    tx <= rand_x;  ty <= rand_y;
                                    random_cnt <= 0;
                                end
                                else
                                    random_cnt <= random_cnt + 1'b1;
                            end
                        end

                        default: ;                          // 定靶不動
                    endcase

                    // 射擊
                    if (fire) shots <= shots - 1'b1;
                    if (fire_d) begin
                        if (gain != 0) begin
                            score     <= score + gain;
                            flash_cnt <= FLASH_CNT;
                        end
                        else                                // 沒中 -5，最低 0 分
                            score <= (score < 5) ? 10'd0 : score - 10'd5;
                    end

                    // 等最後一發算完分數才結束
                    if (!fire && !fire_d && (time_left == 0 || shots == 0))
                        state <= OVER;
                end

                default: state <= START;
            endcase
        end
    end

    // ---------------- LCD ----------------
    wire [7:0] t1 = 8'h30 + time_left / 10, t0 = 8'h30 + time_left % 10;
    wire [7:0] n1 = (shots >= 10) ? "1" : " ";
    wire [7:0] n0 = 8'h30 + shots % 10;
    // 分數靠右，前面的 0 用空白取代
    wire [7:0] s3 = (score >= 1000) ? "1" : " ";
    wire [7:0] s2 = (score >= 100)  ? 8'h30 + (score / 100) % 10 : " ";
    wire [7:0] s1 = (score >= 10)   ? 8'h30 + (score / 10)  % 10 : " ";
    wire [7:0] s0 = 8'h30 + score % 10;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            LCD_line1 <= {16{" "}};
            LCD_line2 <= {16{" "}};
        end
        else if (state == OVER) begin
            LCD_line1 <= "   GAME  OVER   ";
            LCD_line2 <= {"   SCORE:", s3, s2, s1, s0, "   "};
        end
        else begin
            LCD_line1 <= {"TIME:", t1, t0, "  SHOT:", n1, n0};
            LCD_line2 <= {"MODE", 8'h31 + mode, " SCORE:", s3, s2, s1, s0};
        end
    end

    // ---------------- VGA ----------------
    wire [9:0]  dx = (X > tx) ? X - tx : tx - X;
    wire [9:0]  dy = (Y > ty) ? Y - ty : ty - Y;
    wire [20:0] d2 = dx * dx + dy * dy;

    wire in_target = (d2 <= R * R);
    // 紅藍相間：70 紅、60 藍、50 紅、40 藍、30 紅、20 藍、10 紅
    wire is_blue = (d2 <= 60 * 60 && d2 > 50 * 50) ||
                   (d2 <= 40 * 40 && d2 > 30 * 30) ||
                   (d2 <= 20 * 20 && d2 > 10 * 10);

    wire [9:0] cx = (X > ax) ? X - ax : ax - X;
    wire [9:0] cy = (Y > ay) ? Y - ay : ay - Y;
    wire in_cross = (cx <= 1 && cy <= AIM_LEN) || (cy <= 1 && cx <= AIM_LEN);

    always @(posedge clk25M) begin
        if (!rst)           {VGA_R, VGA_G, VGA_B} <= 24'h000000;
        else if (in_cross)  {VGA_R, VGA_G, VGA_B} <= 24'hFFFFFF;
        else if (in_target) {VGA_R, VGA_G, VGA_B} <= flashing ? 24'hFFFF00 :
                                                     is_blue  ? 24'h0060FF : 24'hFF0000;
        else                {VGA_R, VGA_G, VGA_B} <= 24'h000000;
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
