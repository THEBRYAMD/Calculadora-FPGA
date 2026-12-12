module calculator (
    input clk,
    input rst_n,

    input [7:0] key,
    input key_valid,

    output reg signed [20:0] display_value,
    output reg [1:0] operation,
    output result_valid,

    output [9:0] first_operand,
    output [9:0] second_operand,
    output [1:0] phase,
    output [1:0] entered_digits
);

    localparam S_INPUT_A = 2'd0;
    localparam S_INPUT_B = 2'd1;
    localparam S_RESULT  = 2'd2;

    reg [1:0] state;

    reg [9:0] operand_a;
    reg [9:0] operand_b;

    reg [1:0] digit_count;

    reg signed [20:0] result;

    wire signed [20:0] alu_result;
    wire is_digit;
    wire [9:0] digit;

    assign is_digit = (key >= 8'h30 &&
                       key <= 8'h39);

    assign digit = {6'b0, key[3:0]};

    assign result_valid = (state == S_RESULT);
    assign first_operand = operand_a;
    assign second_operand = operand_b;
    assign phase = state;
    assign entered_digits = digit_count;

    // Unidad aritmetica
    alu arithmetic_unit (
        .a(operand_a),
        .b(operand_b),
        .op(operation),
        .result(alu_result)
    );

    // Seleccion del valor para la pantalla
    always @(*) begin
        case (state)
            S_INPUT_A:
                display_value = {11'b0, operand_a};

            S_INPUT_B:
                display_value = {11'b0, operand_b};

            S_RESULT:
                display_value = result;

            default:
                display_value = 21'sd0;
        endcase
    end

    // Control principal
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            state       <= S_INPUT_A;
            operand_a   <= 10'd0;
            operand_b   <= 10'd0;
            digit_count <= 2'd0;
            operation   <= 2'd0;
            result      <= 21'sd0;

        end else if (key_valid) begin

            // Tecla de borrado
            if (key == "*") begin

                state       <= S_INPUT_A;
                operand_a   <= 10'd0;
                operand_b   <= 10'd0;
                digit_count <= 2'd0;
                operation   <= 2'd0;
                result      <= 21'sd0;

            end else begin

                case (state)

                    // Primer operando
                    S_INPUT_A: begin

                        if (is_digit &&
                            digit_count < 2'd3) begin

                            operand_a <=
                                (operand_a << 3) +
                                (operand_a << 1) +
                                digit;

                            digit_count <=
                                digit_count + 2'd1;

                        end else if (digit_count != 0) begin

                            case (key)

                                "A": begin
                                    operation <= 2'b00;
                                    state <= S_INPUT_B;
                                    digit_count <= 0;
                                    operand_b <= 0;
                                end

                                "B": begin
                                    operation <= 2'b01;
                                    state <= S_INPUT_B;
                                    digit_count <= 0;
                                    operand_b <= 0;
                                end

                                "C": begin
                                    operation <= 2'b10;
                                    state <= S_INPUT_B;
                                    digit_count <= 0;
                                    operand_b <= 0;
                                end

                            endcase
                        end
                    end

                    // Segundo operando
                    S_INPUT_B: begin

                        if (is_digit &&
                            digit_count < 2'd3) begin

                            operand_b <=
                                (operand_b << 3) +
                                (operand_b << 1) +
                                digit;

                            digit_count <=
                                digit_count + 2'd1;

                        end else if (key == "#" &&
                                     digit_count != 0) begin

                            result <= alu_result;
                            state <= S_RESULT;

                        end else if (digit_count == 0) begin

                            case (key)
                                "A": operation <= 2'b00;
                                "B": operation <= 2'b01;
                                "C": operation <= 2'b10;
                            endcase

                        end
                    end

                    // Resultado
                    S_RESULT: begin

                        if (is_digit) begin

                            operand_a <= digit;
                            operand_b <= 10'd0;
                            digit_count <= 2'd1;
                            state <= S_INPUT_A;

                        end
                    end

                    default:
                        state <= S_INPUT_A;

                endcase
            end
        end
    end

endmodule
