`timescale 1ns / 1ps

module tb_uart_();

    logic clk;
    logic reset_n;
    logic tx_start;
    logic [7:0] data_in;
    logic tx_serial;
    logic tx_busy;
    logic tx_done;

    // receiver output signals
    logic [7:0] data_out;
    logic rx_done;
    logic parity_error;

    // instantiate the uart_tx module
    // using realistic 100 mhz clock and a scaled baud rate for perfect integer division (100m / 10m = 10 cycles per bit)
    uart_tx #(
        .clk_freq(100_000_000), // 100 mhz system clock
        .baud_rate(10_000_000), // 10 mhz baud rate for crisp simulation
        .parity_type(1'b0)      // 0 = even parity
    ) dut_tx (
        .clk(clk),
        .reset_n(reset_n),
        .tx_start(tx_start),
        .data_in(data_in),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // instantiate the uart_rx module and connect tx_serial directly to rx_serial (loopback)
    uart_rx #(
        .clk_freq(100_000_000), // 100 mhz system clock
        .baud_rate(10_000_000), // 10 mhz baud rate matching tx
        .parity_type(1'b0)      // 0 = even parity
    ) dut_rx (
        .clk(clk),
        .reset_n(reset_n),
        .rx_serial(tx_serial),  // loopback connection from tx output
        .data_out(data_out),
        .rx_done(rx_done),
        .parity_error(parity_error)
    );

    // clock generator (10ns period = 100 mhz internal clock simulation)
    initial begin 
        clk = 0;
        forever #5 clk = ~clk;
    end

    // stimulus process (test scenario)
    initial begin
        // reset and input initialization
        reset_n  = 1'b0; // assert active-low reset
        tx_start = 1'b0;
        data_in  = 8'b0;

        // hold reset for a short duration, then release it
        #40;
        reset_n = 1'b1;
        #40;

        // test 1: transmit character 'a' (binary: 8'b01000001)
        @(posedge clk);
        data_in  = 8'b01000001; 
        tx_start = 1'b1;         // trigger transmission
        
        @(posedge clk);
        tx_start = 1'b0;         // clear start pulse immediately

        // wait until the receiver finishes receiving the byte
        @(posedge rx_done);
        if (data_out == data_in && !parity_error)
            $display("[TEST 1 PASS] Sent: %b | Received: %b | Parity Error: %b", data_in, data_out, parity_error);
        else
            $display("[TEST 1 FAIL] Sent: %b | Received: %b | Parity Error: %b", data_in, data_out, parity_error);
        #500; // small idle pause on the line

        // test 2: transmit value 8'b00000111
        @(posedge clk);
        data_in  = 8'b00000111;
        tx_start = 1'b1;
        
        @(posedge clk);
        tx_start = 1'b0;

        // wait until the second reception finishes
        @(posedge rx_done);
        if (data_out == data_in && !parity_error)
            $display("[TEST 2 PASS] Sent: %b | Received: %b | Parity Error: %b", data_in, data_out, parity_error);
        else
            $display("[TEST 2 FAIL] Sent: %b | Received: %b | Parity Error: %b", data_in, data_out, parity_error);
        #1000;

        $stop;
    end

endmodule