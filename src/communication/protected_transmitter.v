`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/26/2026 02:58:57 PM
// Design Name: 
// Module Name: protected_transmitter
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


module protected_transmitter (
    input  wire       clk,
    input  wire       reset,
    input  wire       bit_tick,
    input  wire       start,
    input  wire [3:0] command,
    input  wire [7:0] error_mask,
    output wire       serial_out,
    output wire       busy,
    output wire       done,
    output wire [7:0] encoded_word,
    output wire [7:0] channel_word,
    output wire [3:0] error_weight
);

    wire [3:0] hamming_distance;

    secded_encoder ENC (
        .data_in(command),
        .codeword(encoded_word)
    );

    assign channel_word = encoded_word ^ error_mask;

    hamming_distance8 MONITOR (
        .A(encoded_word),
        .B(channel_word),
        .threshold(4'b1),
        .difference(),
        .distance(hamming_distance),
        .equal(),
        .within_threshold()
    );

    assign error_weight = hamming_distance;

    serial_tx8 TX (
        .clk(clk),
        .reset(reset),
        .bit_tick(bit_tick),
        .start(start),
        .data_in(channel_word),
        .serial_out(serial_out),
        .busy(busy),
        .done(done)
    );

endmodule

