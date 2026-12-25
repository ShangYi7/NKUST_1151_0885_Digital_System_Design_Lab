vlib work
vlog +acc ../01_design/SET.v ../00_given/testfixture_MD0.v
vsim -novopt work.testfixture1
run -all

vlog +acc ../01_design/SET.v ../00_given/testfixture_MD1.v
vsim -novopt work.testfixture1
run -all

vlog +acc ../01_design/SET.v ../00_given/testfixture_MD2.v
vsim -novopt work.testfixture1
run -all

quit -f

