module Clk_Divider(
    input clk50M,
    input rst,
    output reg clk_div
);
reg [25:0] count;
parameter end_num = 26'd24_999_999;

always @(posedge clk50M or negedge rst)begin
    if (!rst) begin
        count <= 26'd0;
        clk_div <= 1'd0;
    end
    else begin
        if (count == end_num)begin
            count <= 26'd0;
            clk_div <= ~clk_div;
        end
        else begin
            count <= count + 1'd1;
        end
    end
end
endmodule