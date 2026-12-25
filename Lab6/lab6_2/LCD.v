//LCD////////////////////////////////////////////////////////////////////////////
module LCD(clock, reset, LCD_DATA, LCD_EN, LCD_RW, LCD_RS, lcd_line1, lcd_line2);
input 		  clock, reset;
input [127:0] lcd_line1, lcd_line2;
inout 	[7:0] LCD_DATA;
output 	reg	  LCD_EN, LCD_RW, LCD_RS;

// LCD
reg     [3:0]   	state, next_command;
reg     [4:0]   	CHAR_COUNT;
reg 	[7:0] 		DATA_BUS_VALUE;
reg     [255:0] 	ID_data;
reg 	[5:0] 		font_addr;
wire 	[7:0]		font_data;
wire    [7:0]   	Next_Char;

assign LCD_DATA = LCD_RW ? 8'bZZZZZZZZ : DATA_BUS_VALUE;

Custom_font_ROM cr(
    .addr(font_addr), 
    .out_data(font_data)
);
LCD_display_string LCD( 
    .clk(clock), 
    .rst(reset), 
    .index(CHAR_COUNT), 
    .ID_data(ID_data), 
    .out(Next_Char)
);

// clock divider
wire clk_10;
Clk_Divider #(2_499_999) div10(
    .clk50M(clock),
    .rst(reset),
    .clk_div(clk_10)
);
wire clk_400;
Clk_Divider #(62_499) div400(
    .clk50M(clock),
    .rst(reset),
    .clk_div(clk_400)
);
////////////////////////////////

// LCD display
always @(posedge clk_10 or negedge reset) begin
    if(!reset)begin
        ID_data <= {32{" "}};
    end
    else begin
        ID_data[127:0]   <= lcd_line1;
        ID_data[255:128] <= lcd_line2;
    end
end
////////////////////////////////

// LCD state
parameter   RESET 			= 4'd0,
            DROP_LCD_E 		= 4'd1,
            HOLD 			= 4'd2,
            DISPLAY_CLEAR 	= 4'd3,
            MODE_SET 		= 4'd4,
            Print_String 	= 4'd5,
            LINE2 			= 4'd6,
            RETURN_HOME 	= 4'd7,
            CG_RAM_HOME 	= 4'd8,
            write_CG 		= 4'd9;

always @(posedge clk_400 or negedge reset)begin
    if (!reset)begin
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
                    font_addr		<= font_addr + 6'b1;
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
////////////////////////////////

endmodule