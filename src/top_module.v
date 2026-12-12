
module top_module (
    input clk,
    input rst_n,

    output lcd_rs,
    output lcd_e,
    output [3:0] lcd_data
);

    reg [2:0] index;
    reg [7:0] character;

    wire ready;
    wire valid;

    assign valid = (index < 4);

    always @(*) begin
        case (index)
            0: character = 8'h48; // H
            1: character = 8'h4F; // O
            2: character = 8'h4C; // L
            3: character = 8'h41; // A
            default: character = 8'h20;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            index <= 0;
        else if (ready && valid)
        index <= index + 3'd1;
    end

    lcd_driver lcd (
        .clk(clk),
        .rst_n(rst_n),
        .data(character),
        .rs(1'b1),
        .valid(valid),
        .ready(ready),
        .lcd_rs(lcd_rs),
        .lcd_e(lcd_e),
        .lcd_data(lcd_data)
    );

endmodule
