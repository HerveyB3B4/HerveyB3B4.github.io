module top_module (
    input clk,
    input areset,
    input x,
    output z
);
    parameter A = 1'd0, B = 1'd1;
    reg [1:0] state, next_state;
    assign next_state[A] = (~x & ~z & state[A]);
    assign next_state[B] = (x & z & state[A]) | (x & ~z & state[B]) | (~x & z & state[B]);
    always @(posedge clk or posedge areset) begin
        if (areset) state <= 2'b01;
        else state <= next_state;
    end
    assign z = state[A] ? x : ~x;
endmodule
