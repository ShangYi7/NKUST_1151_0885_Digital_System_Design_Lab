module div(
    input clk50M,
    input rst,
    input div_sel,
    output reg clk
);

reg [25:0] count;

wire [25:0] end_num = div_sel ? (26'd2_499_999) : (26'd24_999_999);

always @(posedge clk50M or negedge rst) begin
    if(!rst)begin
        count <= 26'd0;
        clk <= 1'b0;
    end
    else begin
        if(count >= end_num)begin
            count <= 26'd0;
            clk <= ~clk;
        end
        else begin
            count <= count + 1'd1;
        end
    end
end

endmodule