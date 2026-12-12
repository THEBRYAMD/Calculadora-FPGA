
`timescale 1ns/1ps

module tb_calculator;

    reg clk = 0;
    reg rst_n = 0;

    reg [7:0] key = 0;
    reg key_valid = 0;

    wire signed [20:0] display_value;
    wire [1:0] operation;
    wire result_valid;

    wire [9:0] first_operand;
    wire [9:0] second_operand;
    wire [1:0] phase;
    wire [1:0] entered_digits;

    integer passed = 0;
    integer failed = 0;

    always #10 clk = ~clk;

    calculator dut (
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

    // Simular pulsacion de una tecla
    task press;
        input [7:0] k;
        begin
            @(negedge clk);
            key = k;
            key_valid = 1;

            @(negedge clk);
            key_valid = 0;

            @(negedge clk);
        end
    endtask

    // Comprobar resultado
    task check_result;
        input signed [20:0] expected;
        begin
            if ((display_value === expected) &&
                (result_valid === 1'b1)) begin

                $display(
                    "PASS: esperado=%0d obtenido=%0d",
                    expected, display_value
                );

                passed = passed + 1;

            end else begin

                $display(
                    "FAIL: esperado=%0d obtenido=%0d",
                    expected, display_value
                );

                failed = failed + 1;

            end
        end
    endtask

    initial begin

        repeat (5) @(negedge clk);
        rst_n = 1;

        $display("--- PRUEBAS CALCULADORA ---");

        // Prueba 1: 12 + 34
        press("1");
        press("2");
        press("A");
        press("3");
        press("4");
        press("#");

        check_result(21'sd46);

        // Prueba 2: 25 - 50
        press("*");
        press("2");
        press("5");
        press("B");
        press("5");
        press("0");
        press("#");

        check_result(-21'sd25);

        // Prueba 3: 999 x 999
        press("*");
        press("9");
        press("9");
        press("9");
        press("C");
        press("9");
        press("9");
        press("9");
        press("#");

        check_result(21'sd998001);

        // Prueba 4: 999 + 999
        press("*");
        press("9");
        press("9");
        press("9");
        press("A");
        press("9");
        press("9");
        press("9");
        press("#");

        check_result(21'sd1998);

        // Prueba 5: 0 x 999
        press("*");
        press("0");
        press("C");
        press("9");
        press("9");
        press("9");
        press("#");

        check_result(21'sd0);

        // Prueba 6: 25 - 25
        press("*");
        press("2");
        press("5");
        press("B");
        press("2");
        press("5");
        press("#");

        check_result(21'sd0);

        // Prueba 7: limite de tres digitos
        press("*");
        press("1");
        press("2");
        press("3");
        press("4");
        press("A");
        press("1");
        press("#");

        check_result(21'sd124);

        // Prueba 8: Reiniciar calculadora
        press("*");

        if ((display_value === 21'sd0) &&
            (first_operand === 10'd0) &&
            (second_operand === 10'd0) &&
            (phase === 2'd0) &&
            (result_valid === 1'b0)) begin

            $display("PASS: Reinicio correcto");
            passed = passed + 1;

        end else begin

            $display("FAIL: Error de reinicio");
            failed = failed + 1;

        end

        $display("----------------------------");
        $display("Pruebas exitosas: %0d", passed);
        $display("Pruebas fallidas: %0d", failed);

        if (failed != 0)
            $fatal(1, "Hay pruebas fallidas");

        $finish;

    end

endmodule
