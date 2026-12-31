module top_module (
    input clk,
    input reset,  // synchronous reset
    input w,
    output z
);
    parameter A = 3'd0, B = 3'd1, C = 3'd2, D = 3'd3, E = 3'd4, F = 3'd5;
    reg [5:0] state, next_state;
    assign next_state[A] = (w & state[A]) | (w & state[D]);
    assign next_state[B] = (~w & state[A]);
    assign next_state[C] = (~w & state[B]) | (~w & state[F]);
    assign next_state[D] = (w & state[B]) | (w & state[C]) | (w & state[E]) | (w & state[F]);
    assign next_state[E] = (~w & state[C]) | (~w & state[E]);
    assign next_state[F] = (~w & state[D]);
    always @(posedge clk) begin
        if (reset) state <= 6'b000001;
        else state <= next_state;
    end
    assign z = (state[E] | state[F]);
endmodule
