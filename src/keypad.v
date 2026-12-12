
module keypad #(
    parameter CLK_HZ = 50_000_000
)(
    input clk,
    input rst_n,
    input [3:0] cols,

    output reg [1:0] row_sel,
    output reg [7:0] key,
    output reg key_valid
);

    localparam [31:0] ROW_TICKS = CLK_HZ / 1000;

    reg [31:0] counter;

    reg [3:0] col_meta;
    reg [3:0] col_sync;

    reg [15:0] scan_bits;
    reg [15:0] candidate;
    reg [2:0] debounce_count;
    reg armed;

    wire [15:0] frame;

    assign frame = {~col_sync, scan_bits[11:0]};

    // Conversion de tecla a ASCII
    function [7:0] decode;
        input [15:0] keys;
        begin
            case (keys)
                16'h0001: decode = "1";
                16'h0002: decode = "2";
                16'h0004: decode = "3";
                16'h0008: decode = "A";

                16'h0010: decode = "4";
                16'h0020: decode = "5";
                16'h0040: decode = "6";
                16'h0080: decode = "B";

                16'h0100: decode = "7";
                16'h0200: decode = "8";
                16'h0400: decode = "9";
                16'h0800: decode = "C";

                16'h1000: decode = "*";
                16'h2000: decode = "0";
                16'h4000: decode = "#";
                16'h8000: decode = "D";

                default: decode = 8'h00;
            endcase
        end
    endfunction

    // Sincronizacion de las entradas
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            col_meta <= 4'b1111;
            col_sync <= 4'b1111;
        end else begin
            col_meta <= cols;
            col_sync <= col_meta;
        end
    end

    // Escaneo y antirrebote
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            counter        <= 0;
            row_sel        <= 0;
            scan_bits      <= 0;
            candidate      <= 0;
            debounce_count <= 0;
            armed          <= 1;
            key            <= 0;
            key_valid      <= 0;

        end else begin
            key_valid <= 0;

            if (counter == ROW_TICKS - 32'd1) begin
                counter <= 0;

                case (row_sel)
                    2'd0: scan_bits[3:0]   <= ~col_sync;
                    2'd1: scan_bits[7:4]   <= ~col_sync;
                    2'd2: scan_bits[11:8]  <= ~col_sync;
                    2'd3: scan_bits[15:12] <= ~col_sync;
                endcase

                row_sel <= row_sel + 2'd1;

                // Procesar un escaneo completo
                if (row_sel == 2'd3) begin

                    if (frame != candidate) begin
                        candidate <= frame;
                        debounce_count <= 3'd1;

                    end else if (debounce_count < 3'd5) begin

                        debounce_count <= debounce_count + 3'd1;

                        if (debounce_count == 3'd4) begin

                            // Teclado liberado
                            if (frame == 16'h0000)
                                armed <= 1;

                            // Nueva pulsacion valida
                            else if (armed && decode(frame) != 8'h00) begin
                                key <= decode(frame);
                                key_valid <= 1;
                                armed <= 0;
                            end
                        end
                    end
                end

            end else begin
                counter <= counter + 32'd1;
            end
        end
    end

endmodule
