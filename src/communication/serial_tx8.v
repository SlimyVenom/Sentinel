`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/26/2026 02:01:48 PM
// Design Name: 
// Module Name: serial_tx8
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module serial_tx8 (
    input  wire       clk,
    input  wire       reset,
    input  wire       bit_tick,
    input  wire       start,
    input  wire [7:0] data_in,
    output wire       serial_out,
    output reg        busy,
    output reg        done
);

    // State Encoding
    localparam IDLE      = 3'd0;
    localparam WAIT_TICK = 3'd1;
    localparam START     = 3'd2;
    localparam DATA      = 3'd3;
    localparam STOP      = 3'd4;

    reg [2:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_count;
    reg       tx_out;

    assign serial_out = tx_out;

    always @(posedge clk) begin
        if (reset) begin
            state     <= IDLE;
            shift_reg <= 8'd0;
            bit_count <= 3'd0;
            tx_out    <= 1'b1;
            busy      <= 1'b0;
            done      <= 1'b0;
        end else begin
            done <= 1'b0;

            case (state)
                IDLE: begin
                    tx_out <= 1'b1;
                    if (start && !busy) begin
                        busy      <= 1'b1;
                        shift_reg <= data_in;
                        state     <= WAIT_TICK;
                    end
                end

                WAIT_TICK: begin
                    if (bit_tick) begin
                        tx_out <= 1'b0;
                        state  <= START;
                    end
                end

                START: begin
                    if (bit_tick) begin
                        tx_out    <= shift_reg[0];
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        bit_count <= 3'd0;
                        state     <= DATA;
                    end
                end

                DATA: begin
                    if (bit_tick) begin
                        if (bit_count == 3'd7) begin
                            tx_out <= 1'b1;
                            state  <= STOP;
                        end else begin
                            tx_out    <= shift_reg[0];
                            shift_reg <= {1'b0, shift_reg[7:1]};
                            bit_count <= bit_count + 1'b1;
                        end
                    end
                end

                STOP: begin
                    if (bit_tick) begin
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule