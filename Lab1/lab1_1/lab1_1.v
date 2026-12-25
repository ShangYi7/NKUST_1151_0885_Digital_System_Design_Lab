// Lab1-1 Priority Encoder：從 MSB 往下找第一個 1 的位置，全 0 時輸出 15
module lab1_1(
    input      [14:0] data,
    output reg [3:0]  Index
);
    integer i;

    // 由低位掃到高位，後面的指定會蓋掉前面的，所以最後留下的就是「最高位的 1」
    always @(*) begin
        Index = 4'd15;
        for (i = 0; i < 15; i = i + 1)
            if (data[i])
                Index = i[3:0];
    end
endmodule
