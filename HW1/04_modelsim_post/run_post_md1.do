vlib work
vlog -work work ../03_quartus/simulation/modelsim/SET.vo
vlog -work work ../00_given/testfixture_MD1.v
vsim -L cycloneive_ver -L altera_ver -t 1ps -novopt work.testfixture1
run -all
quit -f

