`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/02/2026 02:20:38 PM
// Design Name: 
// Module Name: protected_receiver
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


module protected_receiver (
    input  wire       clk,
    input  wire       reset,
    input  wire       bit_tick,
    input  wire       serial_in,
    output wire [7:0] received_word,
    output wire [7:0] corrected_word,
    output wire [3:0] command,
    output wire       command_valid,
    output wire       word_valid,
    output wire       busy,
    output wire       no_error,
    output wire       single_error_corrected,
    output wire       double_error_detected,
    output wire       frame_error
);

    wire [7:0] rx_data_out;
    wire       dec_data_valid;

    serial_rx8 RX (
        .clk(clk),
        .reset(reset),
        .bit_tick(bit_tick),
        .serial_in(serial_in),
        .data_out(rx_data_out),
        .word_valid(word_valid),
        .frame_error(frame_error),
        .busy(busy)
    );

    assign received_word = rx_data_out;

    secded_decoder DEC (
        .received(rx_data_out),
        .data_out(command),
        .corrected_codeword(corrected_word),
        .syndrome(),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .data_valid(dec_data_valid)
    );

    assign command_valid = word_valid & dec_data_valid;

endmodule