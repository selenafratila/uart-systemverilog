vlib work
vlog uart_tx.sv uart_rx.sv tb_uart_.sv
vsim -voptargs=+acc work.tb_uart_
add wave -position insertpoint sim:/tb_uart_/*
run -all