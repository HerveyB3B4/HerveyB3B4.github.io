module top_module (
    input [31:0] a,
    input [31:0] b,
    output [31:0] sum
);
    wire sel, cout0, cout1;
    wire [15:0] sum0, sum1;
    add16(
        .a(a[15:0]), .b(b[15:0]), .cin(0), .sum(sum[15:0]), .cout(sel)
    );
    add16(
        .a(a[31:16]), .b(b[31:16]), .cin(0), .sum(sum0), .cout(cout0)
    );
    add16(
        .a(a[31:16]), .b(b[31:16]), .cin(1), .sum(sum1), .cout(cout1)
    );
    assign sum[31:16] = sel ? sum1 : sum0;
endmodule
