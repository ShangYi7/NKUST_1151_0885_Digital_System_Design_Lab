    // VGA_LAB 版 LCD.v：400Hz 除頻是寫死的，模擬時直接換成快的時脈
    defparam dut.u_LCD.div20.end_num = 3;
    reg fast = 0; always #40 fast = ~fast;
    initial force dut.u_LCD.CLK_400HZ = fast;
    wire [7:0] LCD_DATA; wire LCD_EN, LCD_RW, LCD_RS;
    wire [127:0] L1, L2;
    lcd_model lcd(LCD_EN, LCD_RS, LCD_RW, LCD_DATA, L1, L2);
    task lcd_check(input [127:0] e1, input [127:0] e2);
        begin
            #60000;
            check(L1 === e1 && L2 === e2, "LCD text");
            if (L1 !== e1 || L2 !== e2) $display("   got [%s|%s]\n   exp [%s|%s]", L1, L2, e1, e2);
        end
    endtask
