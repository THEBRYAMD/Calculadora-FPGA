
module alu (
    input [9:0] a,
    input [9:0] b,
    input [1:0] op,

    output reg signed [20:0] result
);

    wire signed [20:0] A;
    wire signed [20:0] B;

    assign A = {11'b0, a};
    assign B = {11'b0, b};

    always @(*) begin
        case (op)
            2'b00: result = A + B;
            2'b01: result = A - B;
            2'b10: result = A * B;
            default: result = 21'sd0;
        endcase
    end

endmodule
