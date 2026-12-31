module top_module (
    input clk,
    input areset,
    input x,
    output z
);
    parameter IDLE = 2'd0, ONE = 2'd1, ZERO = 2'd2;
    reg [1:0] state, next_state;
    always @(*) begin
        case (state)
            IDLE: next_state = x ? ONE : IDLE;
            ONE: next_state = x ? ZERO : ONE;
            ZERO: next_state = x ? ZERO : ONE;
        endcase
    end
    always @(posedge clk or posedge areset) begin
        if (areset) state <= IDLE;
        else state <= next_state;
    end
    assign z = (state == ONE);
endmodule
