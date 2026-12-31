module top_module (
    input clk,
    input aresetn,  // Asynchronous active-low reset
    input x,
    output z
);
    parameter IDLE = 2'd0, S1 = 2'd1, S10 = 2'd2;
    reg [1:0] state, next_state;
    always @(*) begin
        case (state)
            IDLE: next_state = x ? S1 : IDLE;
            S1: next_state = x ? S1 : S10;
            S10: next_state = x ? S1 : IDLE;
        endcase
    end
    always @(posedge clk or negedge aresetn) begin
        if (!aresetn) state <= IDLE;
        else state <= next_state;
    end
    assign z = (state == S10) && x;
endmodule
