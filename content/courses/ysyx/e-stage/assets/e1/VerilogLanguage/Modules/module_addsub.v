module top_module (
    input [31:0] a,
    input [31:0] b,
    input sub,
    output [31:0] sum
);
    wire [31:0] b_com;
    wire cout, x;
    assign b_com = {32{sub}} ^ b;
    add16(
        .a(a[15:0]), .b(b_com[15:0]), .cin(sub), .sum(sum[15:0]), .cout(cout)
    );
    add16(
        .a(a[31:16]), .b(b_com[31:16]), .cin(cout), .sum(sum[31:16]), .cout(x)
    );
endmodule
