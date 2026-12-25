vlib work
vlog -work work ../03_quartus/simulation/modelsim/LBP.vo
vlog -work work  testfixture_post.v
vsim -t 1ps -L cycloneive_ver -L altera_ver -novopt work.testfixture
run -all
quit -f
