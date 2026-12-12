
module top_module (
    input clk,
    input reset_btn,

    input [3:0] cols,
    output [3:0] rows,

    output lcd_rs,
    output lcd_e,
    output [3:0] lcd_data
);
    wire rst_n;

    assign rst_n = ~reset_btn;
    // Senales del teclado
    wire [7:0] key;
    wire key_valid;
    wire [1:0] row_sel;

    // Senales de la calculadora
    wire signed [20:0] display_value;
    wire [1:0] operation;
    wire result_valid;

    wire [9:0] first_operand;
    wire [9:0] second_operand;
    wire [1:0] phase;
    wire [1:0] entered_digits;

    // Senales de la pantalla
    wire lcd_ready;
    wire lcd_valid;
    wire lcd_mode;
    wire [7:0] lcd_byte;

    // Control de filas del teclado
    assign rows[0] =
        (row_sel == 2'd0) ? 1'b0 : 1'bz;

    assign rows[1] =
        (row_sel == 2'd1) ? 1'b0 : 1'bz;

    assign rows[2] =
        (row_sel == 2'd2) ? 1'b0 : 1'bz;

    assign rows[3] =
        (row_sel == 2'd3) ? 1'b0 : 1'bz;

    // Modulo del teclado
    keypad teclado (
        .clk(clk),
        .rst_n(rst_n),
        .cols(cols),
        .row_sel(row_sel),
        .key(key),
        .key_valid(key_valid)
    );

    // Modulo de calculo
    calculator calculadora (
        .clk(clk),
        .rst_n(rst_n),
        .key(key),
        .key_valid(key_valid),
        .display_value(display_value),
        .operation(operation),
        .result_valid(result_valid),
        .first_operand(first_operand),
        .second_operand(second_operand),
        .phase(phase),
        .entered_digits(entered_digits)
    );

    // Control de visualizacion
    calculator_display visualizacion (
        .clk(clk),
        .rst_n(rst_n),
        .first_operand(first_operand),
        .second_operand(second_operand),
        .display_value(display_value),
        .operation(operation),
        .phase(phase),
        .entered_digits(entered_digits),
        .lcd_ready(lcd_ready),
        .lcd_valid(lcd_valid),
        .lcd_mode(lcd_mode),
        .lcd_byte(lcd_byte)
    );

    // Controlador LCD
    lcd_driver pantalla (
        .clk(clk),
        .rst_n(rst_n),
        .data(lcd_byte),
        .rs(lcd_mode),
        .valid(lcd_valid),
        .ready(lcd_ready),
        .lcd_rs(lcd_rs),
        .lcd_e(lcd_e),
        .lcd_data(lcd_data)
    );

endmodule
