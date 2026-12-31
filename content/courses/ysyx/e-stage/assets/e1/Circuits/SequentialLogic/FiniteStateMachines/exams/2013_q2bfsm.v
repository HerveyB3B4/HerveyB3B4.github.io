module top_module (
    input clk,
    input resetn,  // active-low synchronous reset
    input x,
    input y,
    output f,
    output g
);
    parameter A = 4'd0,
        F = 4'd1, X0 = 4'd2, X1 = 4'd3, X10 = 4'd4, Y1 = 4'd5, Y2 = 4'd6, G_ON = 4'd7, G_OFF = 4'd8;
    reg [4:0] state, next_state;
    always @(*) begin
        case (state)
            A: next_state = F;
            F: next_state = X0;
            X0: next_state = x ? X1 : X0;
            X1: next_state = x ? X1 : X10;
            X10: next_state = x ? Y1 : X0;
            Y1: next_state = y ? G_ON : Y2;
            Y2: next_state = y ? G_ON : G_OFF;
            G_ON: next_state = G_ON;
            G_OFF: next_state = G_OFF;
        endcase
    end
    always @(posedge clk) begin
        if (!resetn) state <= A;
        else state <= next_state;
    end
    assign f = (state == F);
    assign g = (state == Y1) | (state == Y2) | (state == G_ON);
endmodule
