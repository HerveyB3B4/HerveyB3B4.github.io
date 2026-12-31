module top_module (
    input [3:1] y,
    input w,
    output Y2
);
    // assign Y2 = y == 3'b001 || y == 3'b101 || (w & (y == 3'b010 || y == 3'b100));
    assign Y2 = (y[1] & ~y[2]) | (w & y[3]) | (w & y[2] & ~y[1]);
endmodule
