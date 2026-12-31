module top_module (
    input clk,
    input reset,
    input ena,
    output pm,
    output [7:0] hh,
    output [7:0] mm,
    output [7:0] ss
);
    always @(posedge clk) begin
        if (reset) begin
            pm <= 1'b0;
            hh <= 8'h12;
            mm <= 8'h00;
            ss <= 8'h00;
        end else if (ena) begin
            // second
            if (ss == 8'h59) begin
                ss <= 8'h00;
                // minute
                if (mm == 8'h59) begin
                    mm <= 8'h00;
                    // hour
                    if (hh == 8'h11) begin
                        hh <= 8'h12;
                        pm <= ~pm;
                    end else if (hh == 8'h12) hh <= 8'h01;
                    else if (hh[3:0] == 4'h9) hh <= hh + 8'd7;
                    else hh <= hh + 8'd1;
                end else if (mm[3:0] == 4'h9) mm <= mm + 8'd7;
                else mm <= mm + 8'd1;
            end else if (ss[3:0] == 4'h9) ss <= ss + 8'd7;
            else ss <= ss + 8'd1;
        end
    end
endmodule
