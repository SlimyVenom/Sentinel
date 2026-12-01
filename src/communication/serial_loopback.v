`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/02/2026 02:21:42 PM
// Design Name: 
// Module Name: serial_loopback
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


module serial_loopback #(
    parameter integer CYCLES_PER_TICK = 10
) (
    input  wire       clk,
    input  wire       reset,
    input  wire       start,
    input  wire [3:0] command_in,
    input  wire [7:0] error_mask,

    output wire       serial_line,
    output wire       tx_busy,
    output wire       tx_done,
    output wire       rx_busy,

    output wire [7:0] encoded_word,
    output wire [7:0] channel_word,
    output wire [3:0] error_weight,

    output wire [7:0] received_word,
    output wire [7:0] corrected_word,
    output wire [3:0] command_out,
    output wire       command_valid,
    output wire       word_valid,

    output wire       no_error,
    output wire       single_error_corrected,
    output wire       double_error_detected,
    output wire       frame_error
);

    wire bit_tick;
    wire tx_serial_out;

    tick_generator #(
        .CYCLES_PER_TICK(CYCLES_PER_TICK)
    ) TICK_GEN (
        .clk(clk),
        .reset(reset),
        .tick(bit_tick)
    );

    protected_transmitter TX (
        .clk(clk),
        .reset(reset),
        .bit_tick(bit_tick),
        .start(start),
        .command(command_in),
        .error_mask(error_mask),
        .serial_out(tx_serial_out),
        .busy(tx_busy),
        .done(tx_done),
        .encoded_word(encoded_word),
        .channel_word(channel_word),
        .error_weight(error_weight)
    );

    assign serial_line = tx_serial_out;

    protected_receiver RX (
        .clk(clk),
        .reset(reset),
        .bit_tick(bit_tick),
        .serial_in(tx_serial_out),
        .received_word(received_word),
        .corrected_word(corrected_word),
        .command(command_out),
        .command_valid(command_valid),
        .word_valid(word_valid),
        .busy(rx_busy),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .frame_error(frame_error)
    );

endmodule
