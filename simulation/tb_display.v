
`timescale 1ns/1ps

module tb_display;

    reg clk = 0;
    reg rst_n = 0;

    reg [9:0] a = 12;
    reg [9:0] b = 34;
    reg signed [20:0] value = 46;

    reg [1:0] operation = 0;
    reg [1:0] phase = 2;

    wire lcd_valid;
    wire lcd_mode;
    wire [7:0] lcd_byte;

    always #10 clk = ~clk;

    calculator_display dut (
        .clk(clk),
        .rst_n(rst_n),
        .first_operand(a),
        .second_operand(b),
        .display_value(value),
        .operation(operation),
        .phase(phase),
        .entered_digits(2'd2),
        .lcd_ready(1'b1),
        .lcd_valid(lcd_valid),
        .lcd_mode(lcd_mode),
        .lcd_byte(lcd_byte)
    );

    always @(posedge clk) begin
        if (rst_n && lcd_valid) begin
            if (lcd_mode)
                $write("%c", lcd_byte);
            else
                $write("\nCMD %h: ", lcd_byte);
        end
    end
initial begin

    rst_n = 1;

    #1;
    rst_n = 0;

    a = 0;
    b = 0;
    value = 0;
    operation = 3;
    phase = 0;

    #100;
    rst_n = 1;

    #2000;

    // Primera operacion
    a = 12;
    b = 34;
    operation = 0;
    phase = 2;
    value = 46;

    #100;

    // Diagnostico interno
    $display("\n--- DIAGNOSTICO ---");
    $display("BCD A: %h", dut.bcd_a);
    $display("BCD B: %h", dut.bcd_b);
    $display("BCD R: %h", dut.bcd_result);
    $display("Simbolo: %h", dut.symbol);
    $display("Linea 1: %s", dut.line1);
    $display("Linea 2: %s", dut.line2);
    $display("-------------------");

    #2000;

    // Resta
    a = 25;
    b = 50;
    operation = 1;
    value = -25;

    #2000;

    // Multiplicacion
    a = 999;
    b = 999;
    operation = 2;
    value = 998001;

    #2000;

    $display("\nFin de la simulacion");
    $finish;

end

endmodule
