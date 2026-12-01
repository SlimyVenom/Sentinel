`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/26/2026 01:49:47 PM
// Design Name: 
// Module Name: tick_generator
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



module tick_generator #(
    parameter integer CYCLES_PER_TICK = 10
) (
    input  wire clk,
    input  wire reset,
    output reg  tick
);

    localparam integer COUNT_WIDTH = $clog2(CYCLES_PER_TICK);

    reg [COUNT_WIDTH-1:0] counter;

    always @(posedge clk) begin
        if (reset) begin
            counter <= {COUNT_WIDTH{1'b0}};
            tick    <= 1'b0;
        end
        else begin
            if (counter == CYCLES_PER_TICK - 1)
                counter <= {COUNT_WIDTH{1'b0}};
            else
                counter <= counter + 1'b1;
            tick <= (counter == CYCLES_PER_TICK - 2);
        end
    end

endmodule