module lab2_2 (
    input            clock,
    input            reset,
    input            select,
    output reg [3:0] out
);

    // NOTE: 50,000,000 需要 26 bits (2^26 = 67,108,864)，宣告 26 位元寬度即足夠
    reg [25:0] cont;

    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            // NOTE: 低位準非同步重置，需將計數器與輸出同步歸位
            out  <= 4'b0001;
            cont <= 26'd0;
        end
        else begin
            // NOTE: 50 MHz 經過 50,000,000 次計數 (0 ~ 49,999,999) 代表經過 1 秒
            if (cont >= 50000000 - 1) begin
                cont <= 26'd0;
                if (select) begin
                    // NOTE: select = 1 向左移動，到底 (1000) 則循環回最右邊 (0001)
                    if (out == 4'b1000)
                        out <= 4'b0001;
                    else
                        out <= out << 1;
                end
                else begin
                    // NOTE: select = 0 向右移動，到底 (0001) 則循環回最左邊 (1000)
                    if (out == 4'b0001)
                        out <= 4'b1000;
                    else
                        out <= out >> 1;
                end
            end
            else begin
                cont <= cont + 1'b1;
            end
        end
    end

endmodule