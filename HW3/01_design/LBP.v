`timescale 1ns/10ps
// HW3 局部二值模式 (Local Binary Patterns)
// 3x3 視窗由左往右滑動，每次只需再讀最右邊一行的 3 個 pixel
module LBP ( clk, reset, gray_addr, gray_req, gray_ready, gray_data, lbp_addr, lbp_valid, lbp_data, finish);
input   	clk;
input   	reset;
output  [13:0] 	gray_addr;
output reg      gray_req;
input   	gray_ready;
input   [7:0] 	gray_data;
output  [13:0] 	lbp_addr;
output reg   	lbp_valid;
output  [7:0] 	lbp_data;
output       	finish;

parameter REQ              = 3'd0,
          READ1            = 3'd1,
          READ2            = 3'd2,
          READ3_AND_OUTPUT = 3'd3,
          FINISH_ROUND     = 3'd4,
          FINISH_ALL       = 3'd5;

reg [2:0] currentstate, nextstate;
reg [6:0] gray_x, gray_y;       // 讀取座標
reg [6:0] lbp_x, lbp_y;         // 視窗中心 (寫入) 座標

// 視窗位置：
//   0 1 2
//   3 4 5      4 是中心 gc
//   6 7 8
reg [7:0] buffer [0:8];

wire [6:0] lbp_x_plus  = lbp_x + 7'd1;
wire [6:0] lbp_y_plus  = lbp_y + 7'd1;
wire [6:0] lbp_y_minus = lbp_y - 7'd1;

// 影像剛好 128 x 128，所以 {y, x} 就等於 y*128 + x
assign gray_addr = {gray_y, gray_x};
assign lbp_addr  = {lbp_y, lbp_x};
assign finish    = (currentstate == FINISH_ALL);

// g0~g7 大於等於中心就是 1，權重依序為 2^0~2^7
assign lbp_data = { buffer[8] >= buffer[4], buffer[7] >= buffer[4],
                    buffer[6] >= buffer[4], buffer[5] >= buffer[4],
                    buffer[3] >= buffer[4], buffer[2] >= buffer[4],
                    buffer[1] >= buffer[4], buffer[0] >= buffer[4] };

always @(posedge clk or posedge reset) begin
    if (reset) currentstate <= REQ;
    else       currentstate <= nextstate;
end

always @(*) begin
    case (currentstate)
        REQ:              nextstate = gray_ready ? READ1 : REQ;     // Host 還沒準備好就等
        READ1:            nextstate = READ2;
        READ2:            nextstate = READ3_AND_OUTPUT;
        READ3_AND_OUTPUT: nextstate = FINISH_ROUND;
        FINISH_ROUND:     nextstate = (lbp_x == 7'd126 && lbp_y == 7'd126) ? FINISH_ALL : REQ;
        FINISH_ALL:       nextstate = FINISH_ALL;
        default:          nextstate = REQ;
    endcase
end

always @(posedge clk or posedge reset) begin
    if (reset) begin
        gray_req  <= 1'b0;
        gray_x    <= 7'd0;
        gray_y    <= 7'd0;
        lbp_valid <= 1'b0;
        lbp_x     <= -7'd1;     // 從 -1 開始，前兩個 Round 先把視窗左邊兩行填滿
        lbp_y     <= 7'd1;
        buffer[0] <= 8'd0;  buffer[1] <= 8'd0;  buffer[2] <= 8'd0;
        buffer[3] <= 8'd0;  buffer[4] <= 8'd0;  buffer[5] <= 8'd0;
        buffer[6] <= 8'd0;  buffer[7] <= 8'd0;  buffer[8] <= 8'd0;
    end
    else begin
        case (currentstate)
            // 視窗往左推一格，並要求右上角的 pixel
            REQ: if (gray_ready) begin
                gray_req  <= 1'b1;
                gray_x    <= lbp_x_plus;
                gray_y    <= lbp_y_minus;
                buffer[0] <= buffer[1];  buffer[1] <= buffer[2];
                buffer[3] <= buffer[4];  buffer[4] <= buffer[5];
                buffer[6] <= buffer[7];  buffer[7] <= buffer[8];
            end

            READ1: begin
                buffer[2] <= gray_data;
                gray_y    <= lbp_y;
            end

            READ2: begin
                buffer[5] <= gray_data;
                gray_y    <= lbp_y_plus;
            end

            READ3_AND_OUTPUT: begin
                buffer[8] <= gray_data;
                gray_req  <= 1'b0;
                lbp_valid <= (lbp_x != 7'd127 && lbp_x != 7'd0);    // 視窗還沒填滿時不輸出
            end

            FINISH_ROUND: begin
                lbp_valid <= 1'b0;
                if (lbp_x == 7'd126) begin      // 換行
                    lbp_x <= -7'd1;
                    lbp_y <= lbp_y_plus;
                end
                else lbp_x <= lbp_x_plus;
            end

            default: ;
        endcase
    end
end

endmodule
