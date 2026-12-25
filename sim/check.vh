    // 自動檢查用的共用 task
    integer errors = 0, checks = 0;
    task check(input ok, input [8*48-1:0] msg);
        begin
            checks = checks + 1;
            if (ok !== 1'b1) begin
                errors = errors + 1;
                $display("[FAIL] t=%0t %0s", $time, msg);
            end
        end
    endtask
    task finish_test(input [8*16-1:0] name);
        begin
            if (errors == 0) $display("%0s: PASS (%0d checks)", name, checks);
            else             $display("%0s: FAIL (%0d / %0d)", name, errors, checks);
            $finish;
        end
    endtask
    // 0~9 轉 ASCII（固定 8 bits，才能放進 {} 串接）
    function [7:0] digit(input integer n); digit = "0" + n % 10; endfunction
