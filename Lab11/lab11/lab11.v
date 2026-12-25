// Lab11 俄羅斯方塊 (單格方塊，20 x 10)
// IR 0x12 開始；0x14 左移、0x18 右移；KEY3 切換落下速度 (4 種)；KEY0 reset
// IDLE -0x12-> SPAWN -> FALL -到底-> LOCK -> CLEAR -> SPAWN ... -疊到頂-> OVER
//
// 想改玩法時，大多只要改 parameter / localparam (速度、起始行、顏色)
module lab11 #(
    parameter CLK_HZ  = 50_000_000,
    parameter DEB_CNT = 500_000
)(
    input             clk, rst,
    input             KEY3,
    input             IRDA_RXD,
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

    wire speed_key;
    key_press #(.LIMIT(DEB_CNT)) u_key3(.clk(clk), .rst(rst), .key(KEY3), .pressed(speed_key));

    localparam COLS = 10, ROWS = 20;
    localparam START_COL = 4;           // 起始落下位置：左邊數來第 5 格
    localparam CELL   = 24;             // 每格 24 像素，20 格剛好 480
    localparam LEFT_X = 200;            // 遊戲區左邊界：(640 - 240) / 2
    localparam [23:0] C_WHITE = 24'hFFFFFF, C_BLACK = 24'h000000, C_GRID = 24'h505050;

    localparam IDLE = 3'd0, SPAWN = 3'd1, FALL = 3'd2, LOCK = 3'd3, CLEAR = 3'd4, OVER = 3'd5;

    reg [2:0]      state;
    reg [COLS-1:0] board [0:ROWS-1];    // 已固定的方塊；board[0] 是最上排，bit 0 是最左行
    reg [4:0]      row;                 // 落下中方塊的位置
    reg [3:0]      col;

    // ---------------- 落下速度：每秒 2、4、8、16 格 ----------------
    reg [1:0]  speed;
    reg [25:0] fall_cnt, fall_limit;
    always @(*) begin
        case (speed)
            2'd0:    fall_limit = CLK_HZ / 2  - 1;
            2'd1:    fall_limit = CLK_HZ / 4  - 1;
            2'd2:    fall_limit = CLK_HZ / 8  - 1;
            default: fall_limit = CLK_HZ / 16 - 1;
        endcase
    end
    wire fall_tick = (fall_cnt >= fall_limit);

    always @(posedge clk or negedge rst) begin
        if (!rst)           speed <= 2'd0;
        else if (speed_key) speed <= speed + 1'b1;
    end

    // ---------------- 碰撞判斷 ----------------
    wire [COLS-1:0] cur_line  = board[row];
    wire [COLS-1:0] next_line = board[row + 1'b1];
    wire on_floor  = (row == ROWS - 1) || next_line[col];
    wire can_left  = (col != 0)        && !cur_line[col - 1'b1];
    wire can_right = (col != COLS - 1) && !cur_line[col + 1'b1];

    // ---------------- 主狀態機 ----------------
    integer i;
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            state    <= IDLE;
            row      <= 0;
            col      <= START_COL;
            fall_cnt <= 0;
            for (i = 0; i < ROWS; i = i + 1)
                board[i] <= 0;
        end
        else begin
            case (state)
                IDLE: if (ir_press && key_code == 8'h12) state <= SPAWN;

                SPAWN: begin
                    row      <= 0;
                    col      <= START_COL;
                    fall_cnt <= 0;
                    // 起始格已經被佔住 = 疊到頂部
                    state    <= board[0][START_COL] ? OVER : FALL;
                end

                FALL: begin
                    if (ir_press) begin
                        // 左右移動優先；這個 clock 不處理落下，計數器停在滿的位置下個 clock 再落
                        if      (key_code == 8'h14 && can_left)  col <= col - 1'b1;
                        else if (key_code == 8'h18 && can_right) col <= col + 1'b1;
                    end
                    else if (fall_tick) begin
                        fall_cnt <= 0;
                        if (on_floor) state <= LOCK;
                        else          row   <= row + 1'b1;
                    end
                    else
                        fall_cnt <= fall_cnt + 1'b1;
                end

                LOCK: begin
                    board[row][col] <= 1'b1;
                    state <= CLEAR;
                end

                CLEAR: begin
                    // 一次只固定一格，所以只有這一排可能剛好填滿
                    if (&board[row]) begin
                        for (i = 1; i < ROWS; i = i + 1)
                            if (i <= row) board[i] <= board[i - 1];
                        board[0] <= 0;
                    end
                    state <= SPAWN;
                end

                default: ;              // OVER：停住，等 reset
            endcase
        end
    end

    // ---------------- VGA ----------------
    wire       in_field = (X >= LEFT_X) && (X < LEFT_X + COLS * CELL) && (Y < ROWS * CELL);
    wire [9:0] fx  = X - LEFT_X;
    wire [3:0] gx  = fx / CELL;         // 第幾行
    wire [4:0] px  = fx % CELL;         // 格子內的位置
    wire [4:0] gy  = Y[8:0] / CELL;     // 第幾排
    wire [4:0] py  = Y[8:0] % CELL;

    wire on_grid   = (px == 0) || (py == 0) || (px == CELL - 1) || (py == CELL - 1);
    wire [COLS-1:0] draw_line = board[gy];
    wire is_moving = (state == FALL || state == LOCK) && (gx == col) && (gy == row);
    wire is_block  = draw_line[gx] || is_moving;

    always @(posedge clk25M) begin
        if (!rst)           {VGA_R, VGA_G, VGA_B} <= C_BLACK;
        else if (!in_field) {VGA_R, VGA_G, VGA_B} <= C_WHITE;
        else if (on_grid)   {VGA_R, VGA_G, VGA_B} <= C_GRID;
        else if (is_block)  {VGA_R, VGA_G, VGA_B} <= C_WHITE;
        else                {VGA_R, VGA_G, VGA_B} <= C_BLACK;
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
