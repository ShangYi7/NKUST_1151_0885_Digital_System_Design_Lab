vlib work
vlog -work work ../03_quartus/simulation/modelsim/LCD_CTRL.vo
vlog -work work +define+tb2 testfixture_post.v
vsim -t 1ps -L cycloneive_ver -L altera_ver -novopt work.test
run -all
quit -f
