module top_module (
    input clk,
    input reset,
    input [3:1] s,
    output fr3,
    output fr2,
    output fr1,
    output dfr
);
    parameter BELOW = 3'd0,
        LOW_UP = 3'd1, LOW_DOWN = 3'd2, HIGH_UP = 3'd3, HIGH_DOWN = 3'd4, ABOVE = 3'd5;
    reg [2:0] state, next_state;
    always @(*) begin
        case (state)
            BELOW: begin
                case (s)
                    3'b000: next_state = BELOW;
                    3'b001: next_state = LOW_UP;
                    3'b011: next_state = HIGH_UP;
                    3'b111: next_state = ABOVE;
                endcase
            end
            LOW_UP: begin
                case (s)
                    3'b000: next_state = BELOW;
                    3'b001: next_state = LOW_UP;
                    3'b011: next_state = HIGH_UP;
                    3'b111: next_state = ABOVE;
                endcase
            end
            LOW_DOWN: begin
                case (s)
                    3'b000: next_state = BELOW;
                    3'b001: next_state = LOW_DOWN;
                    3'b011: next_state = HIGH_UP;
                    3'b111: next_state = ABOVE;
                endcase
            end
            HIGH_UP: begin
                case (s)
                    3'b000: next_state = BELOW;
                    3'b001: next_state = LOW_DOWN;
                    3'b011: next_state = HIGH_UP;
                    3'b111: next_state = ABOVE;
                endcase
            end
            HIGH_DOWN: begin
                case (s)
                    3'b000: next_state = BELOW;
                    3'b001: next_state = LOW_DOWN;
                    3'b011: next_state = HIGH_DOWN;
                    3'b111: next_state = ABOVE;
                endcase
            end
            ABOVE: begin
                case (s)
                    3'b000: next_state = BELOW;
                    3'b001: next_state = LOW_DOWN;
                    3'b011: next_state = HIGH_DOWN;
                    3'b111: next_state = ABOVE;
                endcase
            end
            default: next_state = state;
        endcase
    end
    always @(posedge clk) begin
        if (reset) state <= BELOW;
        else state <= next_state;
    end
    assign fr3 = (state == BELOW);
    assign fr2 = (state == BELOW) | (state == LOW_UP) | (state == LOW_DOWN);
    assign fr1 = (state == BELOW) | (state == LOW_UP) | (state == LOW_DOWN) | (state == HIGH_UP) |
        (state == HIGH_DOWN);
    assign dfr = (state == BELOW) | (state == LOW_DOWN) | (state == HIGH_DOWN);
endmodule
