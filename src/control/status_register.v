`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 01:51:43 PM
// Design Name: 
// Module Name: status_register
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


module status_register (
    input  wire clk,
    input  wire reset,

    input  wire frame_error,
    input  wire word_valid,
    input  wire no_error,
    input  wire single_error_corrected,
    input  wire double_error_detected,

    output reg  status_no_error,   // LED13
    output reg  status_corrected,  // LED14
    output reg  status_rejected    // LED15
);

    always @(posedge clk) begin
        if (reset) begin
            status_no_error <= 1'b0;
            status_corrected <= 1'b0;
            status_rejected  <= 1'b0;
        end
        else if (frame_error) begin
            status_no_error <= 1'b0;
            status_corrected <= 1'b0;
            status_rejected  <= 1'b1;
        end
        else if (word_valid) begin
            if (no_error) begin
                status_no_error <= 1'b1;
                status_corrected <= 1'b0;
                status_rejected  <= 1'b0;
            end
            else if (single_error_corrected) begin
                status_no_error <= 1'b0;
                status_corrected <= 1'b1;
                status_rejected  <= 1'b0;
            end
            else if (double_error_detected) begin
                status_no_error <= 1'b0;
                status_corrected <= 1'b0;
                status_rejected  <= 1'b1;
            end
        end
    end

endmodule
