`timescale 1ns / 1ps

module uart_tx 
  #(parameter int clk_freq = 100_000_000, // system clock frequency (100 MHz)
    parameter int baud_rate = 115_200,    // desired serial speed
    parameter bit parity_type = 1'b0  )   // 0 for even parity, 1 for odd parity 
   (input logic clk, 
    input logic reset_n,
    input logic tx_start, 
    input logic [7:0] data_in,
    output logic tx_serial,
    output logic tx_busy,
    output logic tx_done );

 // defining the FSM states for UART transmission using Gray encoder
 localparam logic [2:0] IDLE   = 3'b000;
 localparam logic [2:0] START  = 3'b001;
 localparam logic [2:0] DATA   = 3'b011;
 localparam logic [2:0] PARITY = 3'b010;
 localparam logic [2:0] STOP   = 3'b110;
 
 logic [2:0] state; // current state
 
 // calculate clock cycles needed for a single serial bit period
 localparam int clks_per_bit = clk_freq / baud_rate;

 // internal registers 
 logic [15:0] clk_count;       // measures the duration of each bit (0 to clks_per_bit)
 logic [2:0]  bit_index;       // index of the bit we are currently sending (0 to 7)
 logic [7:0]  data_buffer;     // copies the input data to keep it stable during the transmission
 logic        parity_bit_calc; // holds the calculated parity bit

 // sequential logic to update the current state
 always_ff @(posedge clk or negedge reset_n) begin 
    if(!reset_n) begin 
       state           <= IDLE;
       tx_serial       <= 1'b1; // serial line sits high during IDLE
       tx_busy         <= 1'b0;
       tx_done         <= 1'b0;
       clk_count       <= 0;
       bit_index       <= 0;
       data_buffer     <= 0;
       parity_bit_calc <= 0;
    end else begin 
        tx_done <= 0; 
        case(state)  
            IDLE : begin
                tx_serial   <= 1'b1;
                tx_busy     <= 0;
                clk_count   <= 0;
                bit_index   <= 0;
                data_buffer <= 0;
                if (tx_start) begin
                    data_buffer <= data_in;
                    tx_busy     <= 1;                          
                    if (parity_type == 1'b0)
                        parity_bit_calc <= ^data_in;  // even parity (XOR)
                    else 
                        parity_bit_calc <= ~^data_in; // odd parity (XNOR)                         
                    
                    tx_serial   <= 0; // pull the line low immediately for the start bit
                    state       <= START;
                    clk_count   <= 0; 
                end
            end            

            START : begin
                tx_serial <= 0; 
                if (clk_count < clks_per_bit - 1) begin
                    clk_count <= clk_count + 1;
                end else begin
                    clk_count <= 0;
                    tx_serial <= data_buffer[0]; // preload the first data bit on state transition
                    state     <= DATA;
                end
            end
            
            DATA: begin
                tx_serial <= data_buffer[bit_index];
                if (clk_count < clks_per_bit - 1) begin
                    clk_count <= clk_count + 1;
                end else begin
                    clk_count <= 0;                 
                    if (bit_index < 7) begin
                        bit_index <= bit_index + 1;
                        tx_serial <= data_buffer[bit_index + 1]; 
                    end else begin
                        bit_index <= 0;
                        tx_serial <= parity_bit_calc; // set the parity bit right as we enter PARITY
                        state     <= PARITY;
                    end
                end
            end
          
            PARITY : begin
                tx_serial <= parity_bit_calc;                      
                if (clk_count < clks_per_bit - 1) begin
                    clk_count <= clk_count + 1;
                end else begin 
                    clk_count <= 0;
                    tx_serial <= 1'b1; // drive the line high directly for the stop bit
                    state     <= STOP;
                end 
            end

            STOP : begin
                tx_serial <= 1'b1; 
                if (clk_count < clks_per_bit - 1) begin
                    clk_count <= clk_count + 1;
                end else begin
                    clk_count <= 0;
                    tx_done   <= 1;
                    tx_busy   <= 0;
                    state     <= IDLE;  
                end 
            end               
            default : state <= IDLE;
        endcase  
    end
 end
endmodule