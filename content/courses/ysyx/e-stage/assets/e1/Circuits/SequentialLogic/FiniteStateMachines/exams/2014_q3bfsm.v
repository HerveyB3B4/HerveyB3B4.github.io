module top_module (
    input clk,
    input reset,  // Synchronous reset
    input x,
    output z
);
    parameter A = 3'b000, B = 3'b001, C = 3'b010, D = 3'b011, E = 3'b100;
    reg [2:0] Y, next_Y;
    always @(*) begin
        case (Y)
            A: next_Y = x ? B : A;
            B: next_Y = x ? E : B;
            C: next_Y = x ? B : C;
            D: next_Y = x ? C : B;
            E: next_Y = x ? E : D;
        endcase
    end
    always @(posedge clk) begin
        if (reset) Y <= A;
        else Y <= next_Y;
    end
    assign z = (Y == D || Y == E);
endmodule
