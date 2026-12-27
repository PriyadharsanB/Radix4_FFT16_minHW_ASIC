// Simple complex twiddle multiplier, 3-multiplier version
//   data    = a + jb   (18-bit signed, 12 fractional bits)
//   twiddle = c + jd   (16-bit signed, 15 fractional bits)
//   real = a*c - b*d
//   imag = a*d + b*c
// Uses three multipliers instead of four:
//   k1 = c*(a+b) k2 = a*(d-c)    k3 = b*(c+d)
//   real = k1 - k3  imag = k1 + k2
// The sums are exact, so the result is identical to the 4-multiplier version.


module complex_twiddle_multiplier (
    input  wire signed [17:0] data_real,
    input  wire signed [17:0] data_imag,
    input  wire signed [15:0] twiddle_real,
    input  wire signed [15:0] twiddle_imag,
    output wire signed [15:0] result_real,
    output wire signed [15:0] result_imag
);

    //Small pre-adders (one more bit each, so nothing overflows)
    wire signed [18:0] sum_ab  = data_real + data_imag;        
    wire signed [16:0] diff_dc = twiddle_imag - twiddle_real; 
    wire signed [16:0] sum_cd  = twiddle_real + twiddle_imag;  
    // Three multiplications (35 bits each)
    wire signed [34:0] k1 = sum_ab    * twiddle_real;   
    wire signed [34:0] k2 = data_real * diff_dc;        
    wire signed [34:0] k3 = data_imag * sum_cd;         
    // Combine (36 bits to be safe)
    wire signed [35:0] sum_real = k1 - k3;   
    wire signed [35:0] sum_imag = k1 + k2;   

  // Result is rounded once (ties away from zero), shifted right by 17
  // (15 for the Q-format + 2 for the Stage 1 divide-by-4), then saturated
  // once to 16-bit signed. Output is therefore already divided by 4.
    
    // Round, shift right by 17, then saturate to 16 bits
    function signed [15:0] round_sat;
        input signed [35:0] v;
        reg   signed [35:0] r;
        begin
            if (v >= 0)
                r = (v + 65536) >>> 17;   
            else
                r = (v + 65535) >>> 17;   
            if (r > 32767)
                round_sat = 16'sh7FFF;
            else if (r < -32768)
                round_sat = 16'sh8000;
            else
                round_sat = r[15:0];
        end
    endfunction

    assign result_real = round_sat(sum_real);
    assign result_imag = round_sat(sum_imag);

endmodule
