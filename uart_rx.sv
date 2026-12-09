`timescale 1ns / 1ps

module uart_rx 
  #(parameter int clk_freq = 100_000_000, // system clock frequency (100 MHz)
    parameter int baud_rate = 115_200,    // desired serial speed
    parameter bit parity_type = 1'b0  )   // 0 for even parity, 1 for odd parity 
   (input  logic clk, 
    input  logic reset_n,
    input  logic rx_serial,
    output logic [7:0] data_out,
    output logic rx_done,
    output logic parity_error );

 // defining the FSM states for UART reception using Gray encoder
 localparam logic [2:0] IDLE   = 3'b000;
 localparam logic [2:0] START  = 3'b001;
 localparam logic [2:0] DATA   = 3'b011;
 localparam logic [2:0] PARITY = 3'b010;
 localparam logic [2:0] STOP   = 3'b110;
 
 logic [2:0] state; // current state
 
 // calculate clock cycles needed for a single serial bit period
 localparam int clks_per_bit = clk_freq / baud_rate;

 // registers used to stabilize the incoming serial signal
 logic rx_sync1, rx_sync2;

 // internal registers 
 logic [15:0] clk_count;     // measures the duration of each bit (0 to clks_per_bit)
 logic [2:0]  bit_index;     // index of the bit we are currently receiving (0 to 7)
 logic [7:0]  data_buffer;   // stores the received bits until the full byte is ready
 logic        parity_bit_rx; // holds the received parity bit

 // passing rx_serial through 2 flip-flops to keep it stable with our clock
 always_ff @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
       rx_sync1 <= 1'b1; // serial line sits high during IDLE
       rx_sync2 <= 1'b1;
    end else begin
       rx_sync1 <= rx_serial;
       rx_sync2 <= rx_sync1;
    end
 end

 // sequential logic to update the current state
 always_ff @(posedge clk or negedge reset_n) begin 
    if (!reset_n) begin 
       state         <= IDLE;
       data_out      <= 8'b0;
       rx_done       <= 1'b0;
       parity_error  <= 1'b0;
       clk_count     <= 0;
       bit_index     <= 0;
       data_buffer   <= 8'b0;
       parity_bit_rx <= 1'b0;
    end else begin 
        rx_done <= 0; 
        case (state)  
            IDLE : begin
                clk_count    <= 0;
                bit_index    <= 0;
                parity_error <= 0;
                // start bit detected when the line goes low
                if (rx_sync2 == 1'b0) begin
                    state <= START;
                end
            end            

            START : begin
                // wait half a bit time to check the middle of the start bit
                if (clk_count < (clks_per_bit / 2) - 1) begin
                    clk_count <= clk_count + 1;
                end else begin
                    if (rx_sync2 == 1'b0) begin
                        clk_count <= 0;
                        state     <= DATA;
                    end else begin
                        // line went back high, so it was just noise
                        state <= IDLE;
                    end
                end
            end
            
            DATA : begin
                if (clk_count < clks_per_bit - 1) begin
                    clk_count <= clk_count + 1;
                end else begin
                    clk_count              <= 0;
                    data_buffer[bit_index] <= rx_sync2; // read the current bit in the middle
                    if (bit_index < 7) begin
                        bit_index <= bit_index + 1;
                    end else begin
                        bit_index <= 0;
                        state     <= PARITY;
                    end
                end
            end
          
            PARITY : begin
                if (clk_count < clks_per_bit - 1) begin
                    clk_count <= clk_count + 1;
                end else begin 
                    clk_count     <= 0;
                    parity_bit_rx <= rx_sync2; // save the received parity bit
                    state         <= STOP;
                end 
            end

            STOP : begin
                if (clk_count < clks_per_bit - 1) begin
                    clk_count <= clk_count + 1;
                end else begin
                    clk_count <= 0;
                    data_out  <= data_buffer;
                    rx_done   <= 1;
                    // compare received parity with calculated parity
                    if (parity_type == 1'b0)
                        parity_error <= (parity_bit_rx != (^data_buffer));  // even parity (XOR)
                    else
                        parity_error <= (parity_bit_rx != (~^data_buffer)); // odd parity (XNOR)
                    state <= IDLE;  
                end 
            end               
            default : state <= IDLE;
        endcase  
    end
 end
endmodule