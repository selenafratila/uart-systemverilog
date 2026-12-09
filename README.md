# Parameterized UART TX/RX Transceiver in SystemVerilog

A simple, synthesizable UART (Universal Asynchronous Receiver-Transmitter) design implemented in SystemVerilog, verified through a self-checking loopback testbench in ModelSim.

## Features
- **Configurable Parameters:** System clock frequency (`clk_freq`), baud rate (`baud_rate`), and parity mode (`parity_type`: `0` = Even parity, `1` = Odd parity).
- **Gray-Coded FSMs:** Both `uart_tx` and `uart_rx` use 3-bit Gray encoding (`IDLE`, `START`, `DATA`, `PARITY`, `STOP`) to minimize switching glitches during state transitions.
- **2-FF Synchronizer & Mid-Bit Sampling:** `uart_rx` passes the asynchronous `rx_serial` input through a two-stage flip-flop synchronizer (`rx_sync1`, `rx_sync2`) and samples the start bit at `clks_per_bit / 2` to filter out line noise.
- **Self-Checking Loopback Testbench:** Connects `tx_serial` directly to `rx_serial` and automatically verifies transmitted vs. received bytes (`8'b01000001` and `8'b00000111`) along with parity validation (`[TEST 1 PASS]`, `[TEST 2 PASS]`).

## Project Structure
- `uart_tx.sv` — Parameterized UART transmitter module.
- `uart_rx.sv` — Parameterized UART receiver module with 2-FF input synchronizer and parity checker.
- `tb_uart_.sv` — Self-checking loopback testbench (`100 MHz` clock, `10 Mbps` baud rate for fast simulation).
- `sim.do` — ModelSim TCL automation script for compilation, simulation, and waveform setup.

## ModelSim waveform and transcript output showing passing tests and FSM state transitions
<img width="1908" height="1016" alt="Screenshot 2026-12-09 230052" src="https://github.com/user-attachments/assets/81504472-1598-4fcf-8278-d8a087410744" />


## How to Run (ModelSim)
1. Open ModelSim and change the working directory (`File -> Change Directory...`) to this project folder.
2. In the **Transcript** console, run:
   ```tcl
   do sim.do
