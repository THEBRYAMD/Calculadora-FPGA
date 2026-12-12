
module lcd_driver #(
    parameter CLK_HZ = 50_000_000
)(
    input clk,
    input rst_n,

    input [7:0] data,
    input rs,
    input valid,
    output ready,

    output reg lcd_rs,
    output reg lcd_e,
    output reg [3:0] lcd_data
);

    localparam US = CLK_HZ / 1_000_000;

    reg [31:0] timer;
    reg [2:0] state;
    reg [3:0] init_step;

    reg [7:0] tx;
    reg low_pending;
    reg [7:0] init_cmd;

    assign ready = (state == 1 && init_step == 9);

    // Comandos de inicializacion
    always @(*) begin
        case (init_step)
            0, 1, 2: init_cmd = 8'h30;
            3: init_cmd = 8'h20;
            4: init_cmd = 8'h28;
            5: init_cmd = 8'h08;
            6: init_cmd = 8'h01;
            7: init_cmd = 8'h06;
            8: init_cmd = 8'h0C;
            default: init_cmd = 8'h00;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timer       <= 0;
            state       <= 0;
            init_step   <= 0;
            tx          <= 0;
            low_pending <= 0;
            lcd_rs      <= 0;
            lcd_e       <= 0;
            lcd_data    <= 0;
        end else begin
            case (state)

                // Esperar 50 ms al encender
                0: begin
                    if (timer == US * 50000 - 1) begin
                        timer <= 0;
                        state <= 1;
                    end else
                        timer <= timer + 1;
                end

                // Cargar comando o caracter
                1: begin
                    if (init_step < 9) begin
                        tx <= init_cmd;
                        lcd_rs <= 0;
                        lcd_data <= init_cmd[7:4];
                        low_pending <= (init_step >= 4);
                        timer <= 0;
                        state <= 2;
                    end else if (valid) begin
                        tx <= data;
                        lcd_rs <= rs;
                        lcd_data <= data[7:4];
                        low_pending <= 1;
                        timer <= 0;
                        state <= 2;
                    end
                end

                // Estabilizar datos
                2: begin
                    if (timer == US - 1) begin
                        timer <= 0;
                        lcd_e <= 1;
                        state <= 3;
                    end else
                        timer <= timer + 1;
                end

                // Pulso Enable
                3: begin
                    if (timer == US - 1) begin
                        timer <= 0;
                        lcd_e <= 0;
                        state <= 4;
                    end else
                        timer <= timer + 1;
                end

                // Esperar y enviar segundo nibble
                4: begin
                    if (timer == US * 5000 - 1) begin
                        timer <= 0;

                        if (low_pending) begin
                            lcd_data <= tx[3:0];
                            low_pending <= 0;
                            state <= 2;
                        end else begin
                            if (init_step < 9)
                                init_step <= init_step + 4'd1;

                            state <= 1;
                        end
                    end else
                        timer <= timer + 1;
                end

                default: state <= 0;

            endcase
        end
    end

endmodule
