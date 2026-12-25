// Lab2-1：指撥開關直接對應 LEDR，LEDG 以二進制顯示目前亮幾顆
module lab2_1(
	input      [17:0] sw,
	output     [17:0] ledr,
	output reg [7:0]  ledg
);

assign ledr = sw;

integer i;

always @(*) begin
	ledg = 0;
	for (i = 0; i < 18; i = i + 1)
		ledg = ledg + sw[i];
end

endmodule
