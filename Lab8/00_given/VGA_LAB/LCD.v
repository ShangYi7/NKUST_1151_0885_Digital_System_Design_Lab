//LCD////////////////////////////////////////////////////////////////////////////
module LCD(Clk, rst, LCD_DATA, LCD_EN, LCD_RW, LCD_RS, /*mode, time_in, point_in,*/ LCD_line1, LCD_line2);
input 			Clk, rst;
//input    [1:0] 	mode;
//input    [7:0] 	time_in,point_in;
input	[127:0] LCD_line1, LCD_line2;
inout 	[7:0] 	LCD_DATA;
output 			LCD_EN, LCD_RW, LCD_RS;

reg 	[3:0] 	state, next_command;
// Enter new ASCII hex data above for LCD Display
reg 	[7:0] 	DATA_BUS_VALUE;
wire	[7:0] 	Next_Char;
reg 	[19:0] 	CLK_COUNT_400HZ;
reg 	[4:0] 	CHAR_COUNT;
reg 			CLK_400HZ, LCD_RW, LCD_EN, LCD_RS;
reg		[255:0] ID_data;

reg 	[5:0]   font_addr;
wire 	[7:0]	font_data;

parameter
	RESET 			= 4'h0,
	DROP_LCD_E 		= 4'h1,
	HOLD 			= 4'h2,
	DISPLAY_CLEAR 	= 4'h3,
	MODE_SET 		= 4'h4,
	Print_String 	= 4'h5,
	LINE2 			= 4'h6,
	RETURN_HOME 	= 4'h7,
	CG_RAM_HOME 	= 4'h8,
	write_CG 		= 4'h9;


assign LCD_DATA = LCD_RW ? 8'bZZZZZZZZ : DATA_BUS_VALUE;

Custom_font_ROM ROM_U(.addr(font_addr), .out_data(font_data));
LCD_display_string u1(.clk(Clk), .rst(rst), .index(CHAR_COUNT), .ID_data(ID_data), .out(Next_Char));

wire clk20;
Clk_Divider #(1_249_999) div20(
	.clk50M(Clk),
	.rst(rst),
	.clk_div(clk20)
);

// 顯示文字
always @(posedge clk20 or negedge rst) begin
	if(!rst)begin
		ID_data <= {32{" "}};
	end
	else begin
		ID_data[127:0]	 <= LCD_line1;
		ID_data[255:128] <= LCD_line2;
	end
end

//=============================除頻===============================
	always @(posedge Clk or negedge rst)begin
		if (!rst)begin
			CLK_COUNT_400HZ <= 20'h00000;
			CLK_400HZ 		<= 1'b0;
		end
		else if (CLK_COUNT_400HZ < 20'h0F424)begin
			CLK_COUNT_400HZ <= CLK_COUNT_400HZ + 1'b1;
		end
		else begin
			CLK_COUNT_400HZ <= 20'h00000;
			CLK_400HZ 		<= ~CLK_400HZ;
		end
	end
 //============================================================
	always @(posedge CLK_400HZ or negedge rst)begin
		if (!rst)begin
			state <= RESET;
		end
		else begin
			case (state)
				RESET : begin  // Set Function to 8-bit transfer and 2 line display with 5x8 Font size
					LCD_EN 			<= 1'b1;
					LCD_RS 			<= 1'b0;
					LCD_RW 			<= 1'b0;
					DATA_BUS_VALUE 	<= 8'h38;
					state 			<= DROP_LCD_E;
					next_command 	<= DISPLAY_CLEAR;
					CHAR_COUNT 		<= 5'b00000;
				end

				// Clear Display (also clear DDRAM content)
				DISPLAY_CLEAR : begin
					LCD_EN 			<= 1'b1;
					LCD_RS 			<= 1'b0;
					LCD_RW 			<= 1'b0;
					DATA_BUS_VALUE 	<= 8'h01;
					state 			<= DROP_LCD_E;
					next_command 	<= MODE_SET;
				end

				// Set write mode to auto increment address and move cursor to the right
				MODE_SET : begin
					LCD_EN 			<= 1'b1;
					LCD_RS 			<= 1'b0;
					LCD_RW 			<= 1'b0;
					DATA_BUS_VALUE 	<= 8'h06;
					state 			<= DROP_LCD_E;
					next_command 	<= CG_RAM_HOME;
				end

				// Write ASCII hex character in first LCD character location
				Print_String : begin
					state 			<= DROP_LCD_E;
					LCD_EN 			<= 1'b1;
					LCD_RS 			<= 1'b1;
					LCD_RW 			<= 1'b0;
					DATA_BUS_VALUE 	<= Next_Char;
					
					// Loop to send out 32 characters to LCD Display  (16 by 2 lines)
					if (CHAR_COUNT < 31)
						CHAR_COUNT <= CHAR_COUNT + 1'b1;
					else
						CHAR_COUNT <= 5'b00000; 

					// Jump to second line?
					if (CHAR_COUNT == 15)
						next_command <= LINE2;
					// Return to first line?
					else if (CHAR_COUNT == 31)
						next_command <= RETURN_HOME;
					else
						next_command <= Print_String;
				end

				// Set write address to line 2 character 1
				LINE2 : begin
					LCD_EN 			<= 1'b1;
					LCD_RS 			<= 1'b0;
					LCD_RW 			<= 1'b0;
					DATA_BUS_VALUE 	<= 8'hC0; //line 2 character 2 ==> 8'hC1
					state 			<= DROP_LCD_E;
					next_command 	<= Print_String;
				end

				// Return write address to first character postion on line 1
				RETURN_HOME : begin
					LCD_EN 			<= 1'b1;
					LCD_RS 			<= 1'b0;
					LCD_RW 			<= 1'b0;
					DATA_BUS_VALUE 	<= 8'h80; //line 1 character 2 ==> 8'h81
					state 			<= DROP_LCD_E;
					next_command 	<= Print_String;
				end
				CG_RAM_HOME : begin
					LCD_EN 			<= 1'b1;
					LCD_RS 			<= 1'b0;
					LCD_RW 			<= 1'b0;
					DATA_BUS_VALUE 	<= 8'h40; //CGRAM begin address = 6'h00
					font_addr		<= 6'd0;//
					state 			<= DROP_LCD_E;
					next_command 	<= write_CG;
				end
				write_CG : begin
					state 			<= DROP_LCD_E;
					LCD_EN 			<= 1'b1;
					LCD_RS 			<= 1'b1;
					LCD_RW 			<= 1'b0;
					DATA_BUS_VALUE 	<= font_data;

					if(font_addr == 6'b111111)begin
						next_command 	<= RETURN_HOME;
					end else begin
						font_addr		<= font_addr + 1;
						next_command 	<= write_CG;
					end
				end

				DROP_LCD_E : begin
					LCD_EN 	<= 1'b0;
					state 	<= HOLD;
				end
				
				HOLD : begin
					state 	<= next_command;
				end
			endcase
		end
	end
endmodule