`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2026 10:26:52 AM
// Design Name: 
// Module Name: edge_detector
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


module edge_detector(
    input  wire clk,
    input  wire reset,
    input  wire level,
    output wire rising_pulse,
    output wire falling_pulse
);

    reg prev;

    always @(posedge clk) begin
        if (reset) begin
            prev <= 1'b0;
        end else begin
            prev <= level;
        end
    end

    assign rising_pulse  = ~reset &  level & ~prev;
    assign falling_pulse = ~reset & ~level &  prev;

endmodule