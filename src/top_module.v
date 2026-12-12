
module top_module (
    input clk,
    input rst_n,

    input [3:0] cols,
    output [3:0] rows,

    output lcd_rs,
    output lcd_e,
    output [3:0] lcd_data
);

    wire [7:0] key;
    wire key_valid;
    wire [1:0] row_sel;

    wire lcd_ready;
    wire lcd_valid;
    wire lcd_mode;
    wire [7:0] lcd_byte;

    reg [7:0] saved_key;
    reg [1:0] state;

    // Activar una sola fila a la vez
    assign rows[0] = (row_sel == 2'd0) ? 1'b0 : 1'bz;
    assign rows[1] = (row_sel == 2'd1) ? 1'b0 : 1'bz;
    assign rows[2] = (row_sel == 2'd2) ? 1'b0 : 1'bz;
    assign rows[3] = (row_sel == 2'd3) ? 1'b0 : 1'bz;

    // Instancia del teclado
    keypad teclado (
        .clk(clk),
        .rst_n(rst_n),
        .cols(cols),
        .row_sel(row_sel),
        .key(key),
        .key_valid(key_valid)
    );

    // Instancia de la pantalla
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

    assign lcd_valid = (state != 2'd0);

    assign lcd_mode = (state == 2'd2);

    assign lcd_byte = (state == 2'd1)
                    ? 8'h80
                    : saved_key;

    // Control de visualizacion
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            saved_key <= 8'h20;
            state <= 2'd0;

        end else begin
            case (state)

                // Esperar una pulsacion
                2'd0: begin
                    if (key_valid) begin
                        saved_key <= key;
                        state <= 2'd1;
                    end
                end

                // Posicionar cursor al inicio
                2'd1: begin
                    if (lcd_ready)
                        state <= 2'd2;
                end

                // Mostrar caracter
                2'd2: begin
                    if (lcd_ready)
                        state <= 2'd0;
                end

                default: state <= 2'd0;

            endcase
        end
    end

endmodule
