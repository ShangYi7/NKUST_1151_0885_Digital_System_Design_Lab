module lab2_3(
    input           clock,
    input           reset,
    input           Up_Down,
    output  [6:0]   out
);


    wire [3:0] count;
    wire clock_div;

    FrequencyDivider u_FreqDiv(.clock(clock),.reset(reset),.clock_div (clock_div));
    Up_Down_Counter u_counter(.clock(clock_div),.reset(reset),.Up_Down(Up_Down),.count(count));
    SevenDisplay u_display(.count(count),.out(out));

endmodule

module FrequencyDivider(
	input clock,
	input reset,
	output reg clock_div
);

	reg [24:0]cont;
	always @( posedge clock or negedge reset)begin
		if(!reset)begin
			cont<=0;
			clock_div<=0;
		end
		else if(cont>=24999999)begin
			cont<=0;
			clock_div<=~clock_div;
		end
		else begin
			cont<=cont+1;
		end
	end

endmodule

module Up_Down_Counter(
	input clock,
	input reset,
	input Up_Down,
	output reg [3:0] count
);
	always @(posedge clock or negedge reset)begin
		if(!reset)begin
			count<=0;
		end
		else begin
			if(Up_Down)begin
				if(count==4'b1111)begin
					count<=0;
				end
				else begin
					count<=count+1;
				end
			end
			else begin
				if(count==4'b0000)begin
					count<=4'b1111;
				end
				else begin
					count<=count-1;
				end
			end
		end
	end

endmodule

module SevenDisplay(
	input  [3:0] count,
	output reg [6:0] out
);

	always @(*)begin
		case (count)
            4'h0: out = 7'b1000000;
            4'h1: out = 7'b1111001;
            4'h2: out = 7'b0100100;
            4'h3: out = 7'b0110000;
            4'h4: out = 7'b0011001;
            4'h5: out = 7'b0010010;
            4'h6: out = 7'b0000010;
            4'h7: out = 7'b1111000;
            4'h8: out = 7'b0000000;
            4'h9: out = 7'b0010000;
            4'hA: out = 7'b0001000;
            4'hb: out = 7'b0000011;
            4'hC: out = 7'b1000110;
            4'hd: out = 7'b0100001;
            4'hE: out = 7'b0000110;
            4'hF: out = 7'b0001110;
            default: out = 7'b1111111;
        endcase
	end
endmodule