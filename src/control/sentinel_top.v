`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 01:53:09 PM
// Design Name: 
// Module Name: lab6d_top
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


module lab6d_top #(
    parameter integer STABLE_CYCLES = 1000000,
    parameter integer BIT_CYCLES    = 10000000,
    parameter integer ANIM_CYCLES   = 25000000
) (
    input  wire        clk,
    input  wire        btnC,
    input  wire        btnU,
    input  wire [15:0] sw,
    output wire [15:0] led
);

    wire sync_reset;
    wire press_pulse;
    wire animation_tick;

    wire        serial_line;
    wire        tx_busy, tx_done, rx_busy;
    wire [7:0]  encoded_word, channel_word, received_word, corrected_word;
    wire [3:0]  error_weight, command_out;
    wire        command_valid, word_valid;
    wire        no_error, single_error_corrected, double_error_detected, frame_error;

    wire [1:0]  mode;
    wire [7:0]  led_pattern;
    wire        status_no_error, status_corrected, status_rejected;

    synchronizer SYNC_RESET (
        .clk(clk),
        .reset(1'b0),
        .async_in(btnU),
        .sync_out(sync_reset)
    );

    button_conditioner #(
        .STABLE_CYCLES(STABLE_CYCLES)
    ) CONDITIONER (
        .clk(clk),
        .reset(sync_reset),
        .button_in(btnC),
        .debounced_level(),
        .press_pulse(press_pulse),
        .release_pulse()
    );

    tick_generator #(
        .CYCLES_PER_TICK(ANIM_CYCLES)
    ) ANIM_TICK_GEN (
        .clk(clk),
        .reset(sync_reset),
        .tick(animation_tick)
    );

    serial_loopback #(
        .CYCLES_PER_TICK(BIT_CYCLES)
    ) LOOPBACK (
        .clk(clk),
        .reset(sync_reset),
        .start(press_pulse),
        .command_in(sw[3:0]),
        .error_mask(sw[11:4]),
        .serial_line(serial_line),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .rx_busy(rx_busy),
        .encoded_word(encoded_word),
        .channel_word(channel_word),
        .error_weight(error_weight),
        .received_word(received_word),
        .corrected_word(corrected_word),
        .command_out(command_out),
        .command_valid(command_valid),
        .word_valid(word_valid),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .frame_error(frame_error)
    );

    led_controller LED_APP (
        .clk(clk),
        .reset(sync_reset),
        .animation_tick(animation_tick),
        .command(command_out),
        .command_valid(command_valid),
        .mode(mode),
        .led_pattern(led_pattern)
    );
    
    status_register STATUS_CAPTURE (
        .clk(clk),
        .reset(sync_reset),
        .frame_error(frame_error),
        .word_valid(word_valid),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .status_no_error(status_no_error),
        .status_corrected(status_corrected),
        .status_rejected(status_rejected)
    );

    assign led[7:0]   = led_pattern;
    assign led[8]     = 1'b0;
    assign led[9]     = 1'b0;
    assign led[10]    = serial_line;
    assign led[11]    = tx_busy;
    assign led[12]    = rx_busy;
    assign led[13]    = status_no_error;
    assign led[14]    = status_corrected;
    assign led[15]    = status_rejected;

endmodule
