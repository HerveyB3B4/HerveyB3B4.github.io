module top_module (
    input clk,
    input load,
    input [255:0] data,
    output [255:0] q
);
    wire [255:0] next_q;
    genvar i, j;
    generate
        for (i = 0; i < 16; i = i + 1) begin
            for (j = 0; j < 16; j = j + 1) begin
                localparam U = (i + 15) % 16;
                localparam D = (i + 1) % 16;
                localparam L = (j + 15) % 16;
                localparam R = (j + 1) % 16;
                wire [3:0] count;
                assign count = 4'd0 + q[U*16+L] + q[U*16+j] + q[U*16+R] + q[i*16+L] + q[i*16+R] +
                    q[D*16+L] + q[D*16+j] + q[D*16+R];
                assign next_q[i*16+j] = (count == 4'd3) || (count == 4'd2 && q[i*16+j]);
            end
        end
    endgenerate
    always @(posedge clk) begin
        if (load) q <= data;
        else q <= next_q;
    end
endmodule
