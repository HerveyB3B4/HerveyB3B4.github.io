// synthesis verilog_input_version verilog_2001
module top_module (
    input [7:0] in,
    output reg [2:0] pos
);
    always @(*) begin
        casez (in[7:0])
            8'bzzzzzzz1: pos = 3'o0;
            8'bzzzzzz1z: pos = 3'o1;
            8'bzzzzz1zz: pos = 3'o2;
            8'bzzzz1zzz: pos = 3'o3;
            8'bzzz1zzzz: pos = 3'o4;
            8'bzz1zzzzz: pos = 3'o5;
            8'bz1zzzzzz: pos = 3'o6;
            8'b1zzzzzzz: pos = 3'o7;
            default: pos = 3'o0;
        endcase
    end
endmodule
