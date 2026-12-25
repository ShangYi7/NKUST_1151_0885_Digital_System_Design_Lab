vlib work
vlog +acc +define+tb3 ../01_design/LCD_CTRL.v ../00_given/testfixture.v
vsim -novopt work.test
run -all
quit -f
