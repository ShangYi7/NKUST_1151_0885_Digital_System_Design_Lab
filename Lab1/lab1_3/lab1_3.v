// Lab1-3 Pipeline：X = (a+b)^2 + (a+b)^3，Z = (a+b+c)(a+b)
// 依投影片切三級 DFF；Z 在 DFF2 之後、X 在 DFF3 之後由組合電路輸出，
// 所以 Z 比 X 早一個 clock 出現(與參考波形相同)
module lab1_3(
    input             clk,
    input             reset,      // 高準位非同步重置
    input      [3:0]  a, b, c,
    output     [15:0] X,
    output     [15:0] Z
);
    // DFF1
    reg [4:0]  sum1;              // a+b，最大 30
    reg [3:0]  c1;
    // DFF2
    reg [4:0]  sum2;
    reg [9:0]  square2;           // (a+b)^2，最大 900
    reg [5:0]  abc2;              // a+b+c，最大 45
    // DFF3
    reg [9:0]  square3;
    reg [14:0] cube3;             // (a+b)^3，最大 27000

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            sum1    <= 0;  c1    <= 0;
            sum2    <= 0;  square2 <= 0;  abc2 <= 0;
            square3 <= 0;  cube3 <= 0;
        end
        else begin
            sum1    <= a + b;
            c1      <= c;

            sum2    <= sum1;
            square2 <= sum1 * sum1;
            abc2    <= sum1 + c1;

            square3 <= square2;
            cube3   <= square2 * sum2;
        end
    end

    assign Z = abc2 * sum2;
    assign X = square3 + cube3;
endmodule
