
module stage2_normalizer (

    input wire signed [17:0] y0_real,
    input wire signed [17:0] y0_imag,
    input wire signed [17:0] y1_real,
    input wire signed [17:0] y1_imag,
    input wire signed [17:0] y2_real,
    input wire signed [17:0] y2_imag,
    input wire signed [17:0] y3_real,
    input wire signed [17:0] y3_imag,

    output wire signed [15:0] out0_real,
    output wire signed [15:0] out0_imag,
    output wire signed [15:0] out1_real,
    output wire signed [15:0] out1_imag,
    output wire signed [15:0] out2_real,
    output wire signed [15:0] out2_imag,
    output wire signed [15:0] out3_real,
    output wire signed [15:0] out3_imag

);

    function signed [15:0] normalize;
        input signed [17:0] value;

        reg signed [18:0] rounded;
        reg signed [18:0] shifted;

        begin
            // Round to nearest, ties away from zero
            if (value >= 0)
                rounded = {value[17], value} + 19'sd2;
            else
                rounded = {value[17], value} + 19'sd1;
            // Divide by 4
            shifted = rounded >>> 2;
            // Saturate to signed 16-bit range
            if (shifted > 19'sd32767)
                normalize = 16'sh7FFF;
            else if (shifted < -19'sd32768)
                normalize = 16'sh8000;
            else
                normalize = shifted[15:0];
        end
    endfunction

    assign out0_real = normalize(y0_real);
    assign out0_imag = normalize(y0_imag);
    assign out1_real = normalize(y1_real);
    assign out1_imag = normalize(y1_imag);
    assign out2_real = normalize(y2_real);
    assign out2_imag = normalize(y2_imag);
    assign out3_real = normalize(y3_real);
    assign out3_imag = normalize(y3_imag);

endmodule
