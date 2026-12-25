// HW2 影像顯示控制器 (LCD_CTRL)
// 流程：read 從 IROM 讀 64 筆 -> calculate 依 cmd 處理 2x2 視窗 -> write 寫回 IRAM -> finish
module LCD_CTRL(clk, reset, cmd, cmd_valid, IROM_Q, IROM_rd, IROM_A, IRAM_valid, IRAM_D, IRAM_A, busy, done);
input clk;
input reset;
input [3:0] cmd;
input cmd_valid;
input [7:0] IROM_Q;
output reg IROM_rd;
output reg [5:0] IROM_A;
output reg IRAM_valid;
output reg [7:0] IRAM_D;
output reg [5:0] IRAM_A;
output busy;
output done;

parameter read = 2'd0, calculate = 2'd1, write = 2'd2, finish = 2'd3;

reg [1:0] current_state, next_state;
reg [6:0] counter;              // 要數到 64，所以需要 7 bits
reg [5:0] index;                // 2x2 視窗左上角的位址，(4,4) 對應 27
reg [7:0] data [0:63];

// ---------------- 2x2 視窗 ----------------
//   p0 p1
//   p2 p3
wire [5:0] idx_0 = index;
wire [5:0] idx_1 = index + 6'd1;
wire [5:0] idx_2 = index + 6'd8;
wire [5:0] idx_3 = index + 6'd9;
wire [7:0] p0 = data[idx_0];
wire [7:0] p1 = data[idx_1];
wire [7:0] p2 = data[idx_2];
wire [7:0] p3 = data[idx_3];

// 位址送出後，IROM 要到下個 posedge 才拿得到資料，所以存放位置要減 1 追回這一拍
wire [5:0] rom_write_idx = counter[5:0] - 6'd1;
wire [5:0] ram_read_idx  = counter[5:0];

// ---------------- 最大、最小、平均 ----------------
wire [7:0] max_01  = (p0 > p1) ? p0 : p1;
wire [7:0] max_23  = (p2 > p3) ? p2 : p3;
wire [7:0] max_val = (max_01 > max_23) ? max_01 : max_23;
wire [7:0] min_01  = (p0 < p1) ? p0 : p1;
wire [7:0] min_23  = (p2 < p3) ? p2 : p3;
wire [7:0] min_val = (min_01 < min_23) ? min_01 : min_23;
// 4 個 8-bit 相加最多 10 bits，先擴展避免溢位；取 [9:2] 等於除以 4 並捨去小數
wire [9:0] sum     = {2'b0, p0} + {2'b0, p1} + {2'b0, p2} + {2'b0, p3};
wire [7:0] avg_val = sum[9:2];

// ---------------- FSM ----------------
assign busy = (current_state == calculate && !cmd_valid) ? 1'b0 : 1'b1;
assign done = (current_state == finish) ? 1'b1 : 1'b0;

always @(posedge clk or posedge reset) begin
    if (reset) current_state <= read;
    else       current_state <= next_state;
end

always @(*) begin
    case (current_state)
        read:      next_state = (counter == 7'd64) ? calculate : read;
        calculate: next_state = (cmd_valid && cmd == 4'd0) ? write : calculate;
        write:     next_state = (counter == 7'd64) ? finish : write;
        finish:    next_state = finish;
        default:   next_state = read;
    endcase
end

// ---------------- 資料處理 ----------------
always @(posedge clk or posedge reset) begin
    if (reset) begin
        counter    <= 7'd0;
        index      <= 6'd27;
        IROM_rd    <= 1'b0;
        IROM_A     <= 6'd0;
        IRAM_valid <= 1'b0;
        IRAM_A     <= 6'd0;
        IRAM_D     <= 8'd0;
    end
    else begin
        case (current_state)
            read: begin
                if (counter < 7'd64) begin
                    IROM_rd <= 1'b1;
                    IROM_A  <= counter[5:0];
                    counter <= counter + 7'd1;
                end
                else IROM_rd <= 1'b0;
                if (counter > 7'd0) data[rom_write_idx] <= IROM_Q;
            end

            calculate: begin
                counter <= 7'd0;
                if (cmd_valid) begin
                    case (cmd)
                        4'd1: if (index > 6'd7)         index <= index - 6'd8;  // 上：已在最上排就不動
                        4'd2: if (index < 6'd48)        index <= index + 6'd8;  // 下
                        4'd3: if (index[2:0] != 3'd0)   index <= index - 6'd1;  // 左
                        4'd4: if (index[2:0] != 3'd6)   index <= index + 6'd1;  // 右
                        4'd5: begin     // Max
                            data[idx_0] <= max_val; data[idx_1] <= max_val;
                            data[idx_2] <= max_val; data[idx_3] <= max_val;
                        end
                        4'd6: begin     // Min
                            data[idx_0] <= min_val; data[idx_1] <= min_val;
                            data[idx_2] <= min_val; data[idx_3] <= min_val;
                        end
                        4'd7: begin     // Average
                            data[idx_0] <= avg_val; data[idx_1] <= avg_val;
                            data[idx_2] <= avg_val; data[idx_3] <= avg_val;
                        end
                        4'd8: begin     // 逆時針旋轉
                            data[idx_0] <= p1; data[idx_1] <= p3;
                            data[idx_2] <= p0; data[idx_3] <= p2;
                        end
                        4'd9: begin     // 順時針旋轉
                            data[idx_0] <= p2; data[idx_1] <= p0;
                            data[idx_2] <= p3; data[idx_3] <= p1;
                        end
                        4'd10: begin    // Mirror X：上下交換
                            data[idx_0] <= p2; data[idx_1] <= p3;
                            data[idx_2] <= p0; data[idx_3] <= p1;
                        end
                        4'd11: begin    // Mirror Y：左右交換
                            data[idx_0] <= p1; data[idx_1] <= p0;
                            data[idx_2] <= p3; data[idx_3] <= p2;
                        end
                        default: ;      // 0 (Write) 由 FSM 處理
                    endcase
                end
            end

            write: begin
                if (counter < 7'd64) begin
                    IRAM_valid <= 1'b1;
                    IRAM_A     <= counter[5:0];
                    IRAM_D     <= data[ram_read_idx];
                    counter    <= counter + 7'd1;
                end
                else IRAM_valid <= 1'b0;
            end

            default: ;
        endcase
    end
end

endmodule
