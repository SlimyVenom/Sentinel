`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2026 10:13:41 AM
// Design Name: 
// Module Name: button_conditioner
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


module button_conditioner #(
    parameter integer STABLE_CYCLES = 1000000
) (
    input  wire clk,
    input  wire reset,
    input  wire button_in,
    output wire debounced_level,
    output wire press_pulse,
    output wire release_pulse
);

    wire sync_out;

    synchronizer SYNC (
        .clk(clk),
        .reset(reset),
        .async_in(button_in),
        .sync_out(sync_out)
    );

    debouncer #(
        .STABLE_CYCLES(STABLE_CYCLES)
    ) DEB (
        .clk(clk),
        .reset(reset),
        .sync_in(sync_out),
        .debounced_level(debounced_level)
    );

    edge_detector EDGE (
        .clk(clk),
        .reset(reset),
        .level(debounced_level),
        .rising_pulse(press_pulse),
        .falling_pulse(release_pulse)
    );

endmodule
