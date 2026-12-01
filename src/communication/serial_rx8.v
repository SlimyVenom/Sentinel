`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/02/2026 01:42:53 PM
// Design Name: 
// Module Name: serial_rx8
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

module serial_rx8 (
    input  wire       clk,
    input  wire       reset,
    input  wire       bit_tick,
    input  wire       serial_in,
    output reg  [7:0] data_out,
    output reg        word_valid,
    output reg        frame_error,
    output reg        busy
);

    localparam WAIT_START   = 2'd0;
    localparam RECEIVE_DATA = 2'd1;
    localparam CHECK_STOP   = 2'd2;

    reg [1:0] state;
    reg [2:0] bit_count;
    reg [7:0] shift_reg;

    always @(posedge clk) begin
        if (reset) begin
            state       <= WAIT_START;
            bit_count   <= 3'd0;
            shift_reg   <= 8'd0;
            data_out    <= 8'd0;
            word_valid  <= 1'b0;
            frame_error <= 1'b0;
            busy        <= 1'b0;
        end else begin
            word_valid  <= 1'b0;
            frame_error <= 1'b0;

            case (state)
                WAIT_START: begin
                    busy <= 1'b0;
                    if (bit_tick && serial_in == 1'b0) begin
                        busy      <= 1'b1;
                        bit_count <= 3'd0;
                        state     <= RECEIVE_DATA;
                    end
                end

                RECEIVE_DATA: begin
                    if (bit_tick) begin
                        shift_reg[bit_count] <= serial_in;

                        if (bit_count == 3'd7) begin
                            state <= CHECK_STOP;
                        end else begin
                            bit_count <= bit_count + 1'b1;
                        end
                    end
                end

                CHECK_STOP: begin
                    if (bit_tick) begin
                        busy <= 1'b0;

                        if (serial_in == 1'b1) begin
                            data_out   <= shift_reg;
                            word_valid <= 1'b1;
                        end else begin
                            frame_error <= 1'b1;
                        end
                        state <= WAIT_START;
                    end
                end

                default: begin
                    state <= WAIT_START;
                    busy  <= 1'b0;
                end
            endcase
        end
    end

endmodule
