module top_module (
    input clk,
    input reset,  // Synchronous reset
    input s,
    input w,
    output z
);
    parameter A = 3'd0, B = 3'd1, C0 = 3'd2, C1 = 3'd3, D0 = 3'd4, D1 = 3'd5, D2 = 3'd6, Z1 = 3'd7;
    reg [2:0] state, next_state;
    always @(*) begin
        case (state)
            A: next_state = s ? B : A;
            B, Z1: next_state = w ? C1 : C0;
            C0: next_state = w ? D1 : D0;
            C1: next_state = w ? D2 : D1;
            D0: next_state = B;
            D1: next_state = w ? Z1 : B;
            D2: next_state = w ? B : Z1;
        endcase
    end
    always @(posedge clk) begin
        if (reset) state <= A;
        else state <= next_state;
    end
    assign z = (state == Z1);
endmodule
