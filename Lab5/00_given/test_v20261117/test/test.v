module test(clk, rst, IRDA_RXD, LCD_DATA, LCD_EN, LCD_RW, LCD_RS, LED);
    input               clk, rst;
    input               IRDA_RXD;
    inout       [7:0]   LCD_DATA;
	 output           LCD_EN, LCD_RS, LCD_RW;
    output  reg [7:0]   LED;

/////////////////////////////////////////////////////
//                                                 //
//                       IR                        //
//                                                 //
/////////////////////////////////////////////////////

////////////////////////DONT MOVE///////////////////////
    wire            IR_READY;
    wire    [31:0]  IR_DATA;

    IR_RECEIVE IR(  .iCLK(clk), .iRST_n(rst),
                    .iIRDA(IRDA_RXD), .oDATA_READY(IR_READY), .oDATA(IR_DATA));
////////////////////////////////////////////////////

	// if key_code = 0x14 , LED shift left
	// if key_code = 0x18 , LED shift right
    always @(negedge IR_READY or negedge rst)begin
        if (!rst)begin
            LED <= 8'd1;
        end
        else begin
            case(IR_DATA[23:16])
                8'h14 : LED <= (LED[7] == 1'd1) ? {{7{1'd0}}, 1'd1} : LED << 1;
                8'h18 : LED <= (LED[0] == 1'd1) ? {1'd1, {7{1'd0}}} : LED >> 1;
            endcase
        end
    end

/////////////////////////////////////////////////////
//                                                 //
//                       LCD                       //
//                                                 //
/////////////////////////////////////////////////////

////////////////////////DONT MOVE///////////////////////
	reg  [127:0] lcd_line1;
	reg  [127:0] lcd_line2;

	LCD u_LCD(
		.clock(clk),
		.reset(rst),
		.LCD_DATA(LCD_DATA),
		.LCD_EN(LCD_EN),
		.LCD_RS(LCD_RS),
		.LCD_RW(LCD_RW),
		.lcd_line1(lcd_line1),
		.lcd_line2(lcd_line2)
	);
/////////////////////////////////////////////////////

	parameter   space   =   8'h20,
				A		=	8'h41,
				B		=	8'h42,
				C       =   8'h43,
				D       =   8'h44,
				I       =   8'h49,
				L		=	8'h4c,
				zero    =   8'h30,
				one     =   8'h31,
				two     =   8'h32,
				three   =   8'h33,
				six		=	8'h36;

	// display text on LCD
	always @(negedge IR_READY or negedge rst)begin
		 if (!rst)begin
				lcd_line1 <= {16{space}}; 	  	
				lcd_line2 <= {16{space}};   	
 		 end														
		 else begin
			  case (IR_DATA[23:16])
					8'h01 : begin
						 lcd_line1 <= {{2{space}}, A, I, D, I, C, L, A, B, space, 8'h00, 8'h01, {3{space}}};
						 lcd_line2 <= {16{space}};
					end
					8'h02 : begin
						 lcd_line1 <= {16{space}};
						 lcd_line2 <= {two, zero, two, six, space, one, one, space, one, two, {6{space}}};
					end 
			  endcase
		 end
	end


endmodule