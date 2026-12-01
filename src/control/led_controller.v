`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 01:49:42 PM
// Design Name: 
// Module Name: led_controller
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


module led_controller (
    input  wire       clk,
    input  wire       reset,
    input  wire       animation_tick,
    input  wire [3:0] command,
    input  wire       command_valid,
    output reg  [1:0] mode,
    output reg  [7:0] led_pattern
);

    always @(posedge clk) begin
        if (reset) begin
            mode        <= 2'd0;
            led_pattern <= 8'h00;
        end
        else if (command_valid && command <= 4'h3) begin
            mode <= command[1:0];

            case (command[1:0])
                2'd0: led_pattern <= 8'h00;
                2'd1: led_pattern <= 8'hFF;
                2'd2: led_pattern <= 8'hAA;
                2'd3: led_pattern <= 8'b00000001;
            endcase
        end
        else if (animation_tick) begin
            case (mode)
                2'd2: led_pattern <= ~led_pattern;
                2'd3: led_pattern <= {led_pattern[6:0], led_pattern[7]};
                default: ;
            endcase
        end
    end

endmodule
