module lab3_3(
input clock,
input reset,
output g,
output y,
output r,
output [6:0] out
);

wire clock_div;
wire [3:0] conts;
FrequencyDivider u_FrequencyDivider(.clock(clock),.reset(reset),.clock_div(clock_div));
traffic_light_controller u_traffic_light_controller(.clock(clock_div),.reset(reset),.g(g),.y(y),.r(r),.conts(conts));
SevenDisplay u_SevenDisplay(.count(conts),.out(out));
endmodule

module FrequencyDivider(
input clock,
input reset,
output reg clock_div
);

reg [24:0] conts;
always @(posedge clock or negedge reset)begin
	if(!reset)begin
		conts<=0;
		clock_div<=0;
	end
	else if(conts==24999999) begin
		clock_div<=~clock_div;
		conts<=0;
	end
	else begin
		conts<=conts+1;
	end
end


endmodule

module traffic_light_controller(
input clock,
input reset,
output reg g,
output reg y,
output reg r,
output reg[3:0] conts
);

reg [3:0] current_state; //0 G 1 Y 2 R
reg [3:0] next_state; //0 G 1 Y 2 R


always @(posedge clock or negedge reset)begin

	if(!reset)begin
		current_state<=0;
		conts<=15;
	end
	else begin
		current_state <= next_state;

		if(conts==0)begin
			case(current_state)
				0:conts<=5;
				1:conts<=10;
				2:conts<=15;
			endcase
		end
		else begin
			conts<=conts-1;
		end
	end
end

// 
always @(*) begin
    case(current_state)
        0: next_state = (conts == 0) ? 1 : 0; // 詨 0 暺嚗雁
        1: next_state = (conts == 0) ? 2 : 1; // 詨 0 蝝嚗雁
        2: next_state = (conts == 0) ? 0 : 2; // 詨 0 血蝬剜蝝
        default: next_state = 0;
    endcase
end

//
always @(*)begin
	case(current_state)
		0:begin
			g=1;
			y=0;
			r=0;
		end
		1:begin
			g=0;
			y=1;
			r=0;
		end
		2:begin
			g=0;
			y=0;
			r=1;
		end
	endcase
end

endmodule

module SevenDisplay(
input [3:0]count,
output reg[6:0] out
);

always @(*)begin
	case(count)
			// 0 ~ 9: 標準十進制數字顯示
			4'h0: out = 7'b100_0000; // 顯示 0 (HEX06 熄滅，HEX05~HEX00 點亮)
			4'h1: out = 7'b111_1001; // 顯示 1
			4'h2: out = 7'b010_0100; // 顯示 2
			4'h3: out = 7'b011_0000; // 顯示 3
			4'h4: out = 7'b001_1001; // 顯示 4
			4'h5: out = 7'b001_0010; // 顯示 5 (黃燈初始秒數)
			4'h6: out = 7'b000_0010; // 顯示 6
			4'h7: out = 7'b111_1000; // 顯示 7
			4'h8: out = 7'b000_0000; // 顯示 8
			4'h9: out = 7'b001_0000; // 顯示 9

			// 10 ~ 15: 4-bit 十六進制字元顯示 (支援紅燈 10 秒、綠燈 15 秒)
			4'hA: out = 7'b000_1000; // 顯示 A (代表 10，紅燈初始秒數)
			4'hB: out = 7'b000_0011; // 顯示 b (代表 11)
			4'hC: out = 7'b100_0110; // 顯示 C (代表 12)
			4'hD: out = 7'b010_0001; // 顯示 d (代表 13)
			4'hE: out = 7'b000_0110; // 顯示 E (代表 14)
			4'hF: out = 7'b000_1110; // 顯示 F (代表 15，綠燈初始秒數)
	endcase
end

endmodule
