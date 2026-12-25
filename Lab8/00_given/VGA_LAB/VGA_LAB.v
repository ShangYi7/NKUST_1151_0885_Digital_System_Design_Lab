module VGA_LAB(
    input clk,  //clk50MHz
    input rst,
    input KEY1,
    input [1:0] SW,

    input IRDA_RXD,

    inout 	[7:0] LCD_DATA,
    output 	LCD_EN, 
    output  LCD_RW, 
    output  LCD_RS,

    output  VGA_HS,
    output  VGA_VS,
    output  VGA_BLANK_N,
    output  VGA_CLOCK,
    output reg [7:0] VGA_R,
    output reg [7:0] VGA_G,
    output reg [7:0] VGA_B
);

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

//==================================================//
//					    IR	 					    //
//==================================================//
wire IR_READY;
wire [31:0] IR_DATA;

IR_RECEIVE IR(
    .iCLK(clk), 
    .iRST_n(rst),
    .iIRDA(IRDA_RXD), 
    .oDATA_READY(IR_READY), 
    .oDATA(IR_DATA)
);

wire [7:0] key_code = IR_DATA[23:16];

localparam ir_two          = 8'h02;
localparam ir_four         = 8'h04;
localparam ir_six          = 8'h06;
localparam ir_eight        = 8'h08;
//==================================================//

//==================================================//
//					    LCD	 					    //
//==================================================//
reg [127:0] LCD_line1, LCD_line2;

LCD u_LCD(
    .Clk(clk),
    .rst(rst),
    .LCD_DATA(LCD_DATA),
    .LCD_EN(LCD_EN),
    .LCD_RS(LCD_RS),
    .LCD_RW(LCD_RW),
    .LCD_line1(LCD_line1),
    .LCD_line2(LCD_line2)
);
//==================================================//

//LFSR
reg [23:0] lfsr;
always@(posedge clk or negedge rst) begin
	if (!rst) begin
		lfsr <= 24'd1;
	end
	else begin
		lfsr <= {lfsr[22:0], lfsr[0] ^ lfsr[17] ^ lfsr[22] ^ lfsr[23]};
	end
end
//////////////////////////////////////

// please enter your code


endmodule