module lab3_1(
input clock,
input reset,
input in,
output [6:0] out
);

parameter s0=0;
parameter s1=1;
parameter s2=2;
parameter s3=3;
parameter s4=4;
parameter s5=5;

wire [3:0] tmp;
wire clock_div;



Frequency_Divider u_Frequency_Divider(.clock(clock),.reset(reset),.clock_div(clock_div));
Moore_machine u_Moore_machine(.clock_div(clock_div),.reset(reset),.in(in),.tmp(tmp));
Seven_Display u_Seven_Display(.tmp(tmp),.out(out));

endmodule

module Frequency_Divider(
input clock,
input reset,
output reg clock_div
);

reg [24:0] conts;

always @(posedge clock or negedge reset)begin
	if(!reset)begin
		clock_div<=0;
		conts<=0;
	end
	else if(conts==24999999)begin
		clock_div<=~clock_div;
		conts<=0;
	end
	else begin
		conts<=conts+1;
	end
end

endmodule

module Moore_machine(
input clock_div,
input reset,
input in,
output reg[3:0]tmp
);

reg [3:0] CurrentState;
reg [3:0] NextState;
always @(posedge clock_div or negedge reset)begin
	if(!reset)begin
		CurrentState<=0;
		tmp<=0;
	end
	else begin
		tmp<=NextState;
		CurrentState<=NextState;
	end
end

always @(*)begin
	case(CurrentState)
		0:NextState=in?3:1;
		1:NextState=in?5:2;
		2:NextState=in?0:3;
		3:NextState=in?1:4;
		4:NextState=in?2:5;
		5:NextState=in?4:0;
		default: NextState = 0;
	endcase
end

endmodule

module Seven_Display(
input [3:0]tmp,
output reg[6:0]out
);
always @(*)begin
	case(tmp)
		0: out = 7'b100_0000; // 0
      1: out = 7'b111_1001; // 1
      2: out = 7'b010_0100; // 2
      3: out = 7'b011_0000; // 3
      4: out = 7'b001_1001; // 4
      5: out = 7'b001_0010; // 5
	  default: out = 7'b111_1111;
	endcase
end



endmodule
