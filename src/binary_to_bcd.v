
module binary_to_bcd (
    input [20:0] binary,
    output reg [27:0] bcd
);

    integer i;
    integer j;

    always @(*) begin

        bcd = 28'd0;

        for (i = 20; i >= 0; i = i - 1) begin

            for (j = 0; j < 7; j = j + 1) begin

                if (bcd[j*4 +: 4] >= 4'd5)
                    bcd[j*4 +: 4] =
                    bcd[j*4 +: 4] + 4'd3;

            end

            bcd = {bcd[26:0], binary[i]};

        end
    end

endmodule
