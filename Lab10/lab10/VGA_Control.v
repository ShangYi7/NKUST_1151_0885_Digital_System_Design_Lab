module VGA_Control(
    input clk,  // clk 50MHz
    input rst,
    output reg VGA_HS, 
    output reg VGA_VS,
    output VGA_BLANK_N, 
    output VGA_CLOCK,
	output reg clk25M,
	output reg [12:0] X, Y
);

// DON'T MOVE
reg [10:0] counterHS;
reg [9:0] counterVS;

parameter H_FRONT = 16;										// state E
parameter H_SYNC  = 96;										// state B
parameter H_BACK  = 48;										// state C
parameter H_ACT   = 640;									// state D
parameter H_BLANK = H_FRONT + H_SYNC + H_BACK;
parameter H_TOTAL = H_FRONT + H_SYNC + H_BACK + H_ACT;

parameter V_FRONT = 11;										// state S
parameter V_SYNC  = 2;										// state P
parameter V_BACK  = 32;										// state Q
parameter V_ACT   = 480;									// state R
parameter V_BLANK = V_FRONT + V_SYNC + V_BACK;
parameter V_TOTAL = V_FRONT + V_SYNC + V_BACK + V_ACT;
assign VGA_SYNC_N = 1'b0;
assign VGA_BLANK_N = ~((counterHS<H_BLANK)||(counterVS<V_BLANK));
assign VGA_CLOCK = ~clk25M;

always@(posedge clk)
	clk25M = ~clk25M;

// DON'T MOVE
always@(posedge clk25M)
begin
	if(!rst) 
		counterHS <= 0;
	else begin
	
		if(counterHS == H_TOTAL) 
			counterHS <= 0;
		else 
			counterHS <= counterHS + 1'b1;
		
		if(counterHS == H_FRONT-1)
			VGA_HS <= 1'b0;
		if(counterHS == H_FRONT + H_SYNC -1)
			VGA_HS <= 1'b1;
			
		if(counterHS >= H_BLANK)							// record X position
			X <= counterHS-H_BLANK;
		else
			X <= 0;	
	end
end

// DON'T MOVE
always@(posedge clk25M)
begin
	if(!rst) 
		counterVS <= 0;
	else begin
	
		if(counterVS == V_TOTAL) 
			counterVS <= 0;
		else if(counterHS == H_TOTAL) 
			counterVS <= counterVS + 1'b1;
			
		if(counterVS == V_FRONT-1)
			VGA_VS <= 1'b0;
		if(counterVS == V_FRONT + V_SYNC -1)
			VGA_VS <= 1'b1;
		if(counterVS >= V_BLANK)							// record Y position
			Y <= counterVS-V_BLANK;
		else
			Y <= 0;
	end
end
//==================================================//

endmodule