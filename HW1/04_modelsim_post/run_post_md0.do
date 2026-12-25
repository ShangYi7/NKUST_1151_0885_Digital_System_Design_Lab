vlib work
vlog -work work ../03_quartus/simulation/modelsim/SET.vo
vlog -work work ../00_given/testfixture_MD0.v
vsim -t 1ps -L cycloneive_ver -L altera_ver -novopt work.testfixture1
run -all
quit -f

