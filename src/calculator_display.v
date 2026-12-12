
module calculator_display (
    input clk,
    input rst_n,

    input [9:0] first_operand,
    input [9:0] second_operand,
    input signed [20:0] display_value,

    input [1:0] operation,
    input [1:0] phase,
    input [1:0] entered_digits,

    input lcd_ready,

    output lcd_valid,
    output lcd_mode,
    output [7:0] lcd_byte
);

    wire negative;
    wire [20:0] magnitude;

    wire [27:0] bcd_a;
    wire [27:0] bcd_b;
    wire [27:0] bcd_result;

    reg [7:0] symbol;

    reg [127:0] line1;
    reg [127:0] line2;

    reg [127:0] snapshot1;
    reg [127:0] snapshot2;
    reg [127:0] tx_line;

    reg [5:0] index;
    reg busy;
    reg initialized;

    // Magnitud del resultado
    assign negative = display_value[20];

    assign magnitude = negative
                     ? (~display_value + 21'd1)
                     : display_value;

    // Conversion de los operandos
    binary_to_bcd conv_a (
        .binary({11'b0, first_operand}),
        .bcd(bcd_a)
    );

    binary_to_bcd conv_b (
        .binary({11'b0, second_operand}),
        .bcd(bcd_b)
    );

    binary_to_bcd conv_result (
        .binary(magnitude),
        .bcd(bcd_result)
    );

    // Convertir un digito BCD a ASCII
    function [7:0] ascii_digit;
        input [3:0] digit;
        begin
            ascii_digit = 8'h30 + {4'b0, digit};
        end
    endfunction

    // Formato de tres digitos
    function [23:0] format_operand;
        input [11:0] digits;

        reg [7:0] hundreds;
        reg [7:0] tens;
        reg [7:0] units;

        begin

            hundreds = 8'h20;
            tens = 8'h20;

            if (digits[11:8] != 0)
                hundreds = ascii_digit(digits[11:8]);

            if (digits[11:4] != 0)
                tens = ascii_digit(digits[7:4]);

            units = ascii_digit(digits[3:0]);

            format_operand = {hundreds, tens, units};

        end
    endfunction

    // Formato del resultado con signo
    function [63:0] format_result;
        input [27:0] digits;
        input sign_bit;

        integer i;
        reg started;

        begin

            format_result = "        ";
            started = 0;

            for (i = 6; i >= 0; i = i - 1) begin

                if (digits[i*4 +: 4] != 0 ||
                    started || i == 0) begin

                    format_result[i*8 +: 8] =
                        ascii_digit(digits[i*4 +: 4]);

                    if (!started && sign_bit)
                        format_result[(i+1)*8 +: 8]
                            = 8'h2D;

                    started = 1;

                end
            end
        end
    endfunction

    // Seleccionar simbolo matematico
    always @(*) begin
        case (operation)
            2'b00: symbol = "+";
            2'b01: symbol = "-";
            2'b10: symbol = "x";
            default: symbol = " ";
        endcase
    end

    // Construir las dos lineas
    always @(*) begin

        line1 = "                ";
        line2 = "                ";

        if (phase == 2'd0) begin

            line1 = {
                format_operand(bcd_a[11:0]),
                "             "
            };

        end else if (phase == 2'd1 &&
                     entered_digits == 0) begin

            line1 = {
                format_operand(bcd_a[11:0]),
                " ",
                symbol,
                "           "
            };

        end else begin

            line1 = {
                format_operand(bcd_a[11:0]),
                " ",
                symbol,
                " ",
                format_operand(bcd_b[11:0]),
                "       "
            };

        end

        if (phase == 2'd2) begin

            line2 = {
                "R: ",
                format_result(bcd_result, negative),
                "     "
            };

        end
    end

    // Interfaz con lcd_driver
    assign lcd_valid = busy;

    assign lcd_mode =
        (index != 6'd0 && index != 6'd17);

    assign lcd_byte =
        (index == 6'd0)  ? 8'h80 :
        (index == 6'd17) ? 8'hC0 :
                         tx_line[127:120];

    // Actualizacion de la pantalla
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            snapshot1   <= 0;
            snapshot2   <= 0;
            tx_line     <= 0;
            index       <= 0;
            busy        <= 0;
            initialized <= 0;

        end else begin

            if (!busy) begin

                // Actualizar solo cuando cambien los datos
                if (!initialized ||
                    line1 != snapshot1 ||
                    line2 != snapshot2) begin

                    snapshot1 <= line1;
                    snapshot2 <= line2;

                    initialized <= 1;
                    index <= 6'd0;
                    busy <= 1;

                end

            end else if (lcd_ready) begin

                if (index == 6'd0)
                    tx_line <= snapshot1;

                else if (index == 6'd17)
                    tx_line <= snapshot2;

                else
                    tx_line <= {tx_line[119:0], 8'h20};

                if (index == 6'd33) begin
                    busy <= 0;
                    index <= 0;
                end else begin
                    index <= index + 6'd1;
                end

            end
        end
    end

endmodule
