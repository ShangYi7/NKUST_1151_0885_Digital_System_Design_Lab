module VGA(clk, rst, VGA_HS, VGA_VS ,VGA_R, VGA_G, VGA_B,VGA_BLANK_N,VGA_CLOCK);

input clk, rst;		//clk 50MHz
output VGA_HS, VGA_VS;
output reg [7:0] VGA_R,VGA_G,VGA_B;
output VGA_BLANK_N,VGA_CLOCK;

//==================================================//
//					VGA Control	 					//
//==================================================//
// DON'T MOVE
wire clk25M;
wire [12:0] X, Y;

VGA_Control u_VGA(
	.clk(clk),
	.rst(rst),
	.VGA_HS(VGA_HS),
	.VGA_VS(VGA_VS),
	.VGA_BLANK_N(VGA_BLANK_N),
	.VGA_CLOCK(VGA_CLOCK),
	.clk25M(clk25M),
	.X(X),
	.Y(Y)
);
//==================================================//

// 顯示暫存器(不一定是顏色資訊)
reg [23:0] color[3:0];	

// VGA 顏色控制
always@(posedge clk25M)begin
	if (!rst) begin
		{VGA_R,VGA_G,VGA_B} <= 24'h000000;
    end
	else begin
		if(X < 320 && Y < 240) begin
			{VGA_R,VGA_G,VGA_B} <= color[0]; 
		end 
		else if(X < 320 && Y >= 240) begin
			{VGA_R,VGA_G,VGA_B} <= color[1];
		end 
		else if(X >= 320 && Y < 240) begin
			{VGA_R,VGA_G,VGA_B} <= color[2];
		end	
		else begin
			{VGA_R,VGA_G,VGA_B} <= color[3];
		end
    end
end

// 主要控制
always@(posedge clk or negedge rst)begin
	if(!rst)begin
		color[0] <= 24'h000000;//
		color[1] <= 24'h000000;//
		color[2] <= 24'h000000;//
		color[3] <= 24'h000000;//
	end else begin
		color[0] <= 24'h0000ff;//blue
		color[1] <= 24'h00ff00;//green
		color[2] <= 24'hff0000;//red
		color[3] <= 24'h00ffff;//
	end
end

endmodule

