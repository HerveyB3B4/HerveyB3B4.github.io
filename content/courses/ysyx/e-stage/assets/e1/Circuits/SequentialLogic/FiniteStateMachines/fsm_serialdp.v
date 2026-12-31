module top_module (
    input clk,
    input in,
    input reset,  // Synchronous reset
    output [7:0] out_byte,
    output done
);  //
    // Modify FSM and datapath from Fsm_serialdata
    parameter IDLE = 4'd0,
        START = 4'd1, PARITY_BIT = 4'd9, CHECK_STOP = 4'd10, STOP = 4'd11, ERROR = 4'd12;
    // Use FSM from Fsm_serial
    reg [3:0] state, next_state;
    always @(*) begin
        case (state)
            IDLE, STOP: next_state = in ? IDLE : START;
            START, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'd8: next_state = state + 4'd1;
            PARITY_BIT: next_state = CHECK_STOP;
            CHECK_STOP: next_state = in ? (odd ? STOP : IDLE) : ERROR;
            ERROR: next_state = in ? IDLE : ERROR;
            default: next_state = IDLE;
        endcase
    end
    always @(posedge clk) begin
        if (reset) state <= IDLE;
        else state <= next_state;
    end
    assign done = (state == STOP);
    // New: Datapath to latch input bits.
    reg [7:0] data;
    always @(posedge clk) begin
        if (reset) data <= 8'h00;
        else if (state >= START && state <= 4'd8) data <= {in, data[7:1]};
    end
    assign out_byte = data;
    // New: Add parity checking.
    wire odd;
    parity parity_inst (
        .clk(clk),
        .reset(reset || state == IDLE || state == STOP),
        .in(in),
        .odd(odd)
    );
endmodule
