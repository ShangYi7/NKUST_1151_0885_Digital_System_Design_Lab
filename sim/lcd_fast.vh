    // test_v20261117 版 LCD.v：加快內部除頻，並用 lcd_model 還原畫面
    defparam dut.u_LCD.div400.end_num = 1;
    defparam dut.u_LCD.div10.end_num  = 3;
    wire [7:0] LCD_DATA; wire LCD_EN, LCD_RW, LCD_RS;
    wire [127:0] L1, L2;
    lcd_model lcd(LCD_EN, LCD_RS, LCD_RW, LCD_DATA, L1, L2);
    task lcd_check(input [127:0] e1, input [127:0] e2);
        begin
            #60000;             // 夠 LCD 重寫兩次以上
            check(L1 === e1 && L2 === e2, "LCD text");
            if (L1 !== e1 || L2 !== e2) $display("   got [%s|%s]\n   exp [%s|%s]", L1, L2, e1, e2);
        end
    endtask
