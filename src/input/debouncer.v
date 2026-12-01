`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2026 10:26:08 AM
// Design Name: 
// Module Name: debouncer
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

module debouncer #(
    parameter integer STABLE_CYCLES = 1000000
) (
    input  wire clk,
    input  wire reset,
    input  wire sync_in,
    output reg  debounced_level
);

    localparam integer COUNT_WIDTH = $clog2(STABLE_CYCLES);

    reg [COUNT_WIDTH-1:0] counter;

    always @(posedge clk) begin
        if (reset) begin
            debounced_level <= 1'b0;
            counter         <= {COUNT_WIDTH{1'b0}};
        end
        else if (sync_in == debounced_level) begin
            counter <= {COUNT_WIDTH{1'b0}};
        end
        else if (counter == STABLE_CYCLES - 1) begin
            debounced_level <= sync_in;
            counter         <= {COUNT_WIDTH{1'b0}};
        end
        else begin
            counter <= counter + 1'b1;
        end
    end

endmodule
