// Simple twiddle engine (combinational, Verilog-2001)
// Input : 4-bit exponent k  (supported: 0,1,2,3,4,6,9)
// Output: 16-bit signed twiddle (15 fractional bits) + operation flags

module twiddle_engine (
    input  wire [3:0]         exponent,
    output reg  signed [15:0] twiddle_real,
    output reg  signed [15:0] twiddle_imag,
    output reg                multiplier_enable,
    output reg                bypass,
    output reg                rotate_minus_j,
    output reg                valid
);

    // Stored coefficients (only W1, W2, W3)
    localparam signed [15:0] W1_R =  16'sd30274;
    localparam signed [15:0] W1_I = -16'sd12540;
    localparam signed [15:0] W2_R =  16'sd23170;
    localparam signed [15:0] W2_I = -16'sd23170;
    localparam signed [15:0] W3_R =  16'sd12540;
    localparam signed [15:0] W3_I = -16'sd30274;

    // Generated coefficients
    // W6 = -j * W2 -> real = W2_I, imag = -W2_R
    wire signed [15:0] W6_R, W6_I;
    //wire signed [15:0] W6_I = -W2_R;
    // W9 = -W1 -> both parts negated
    wire signed [15:0] W9_R, W9_I;
    //wire signed [15:0] W9_I = -W1_I;

    assign W6_R = W2_I;
    assign W6_I = -W2_R;

    assign W9_R = -W1_R;
    assign W9_I = -W1_I;

    always @(*) begin
        // Default = invalid exponent: everything zero
        twiddle_real      = 16'sd0;
        twiddle_imag      = 16'sd0;
        multiplier_enable = 1'b0;
        bypass            = 1'b0;
        rotate_minus_j    = 1'b0;
        valid             = 1'b0;

        case (exponent)
            4'd0: begin   // W0: bypass
                bypass = 1'b1;
                valid  = 1'b1;
            end
            4'd1: begin   // W1
                twiddle_real = W1_R;  twiddle_imag = W1_I;
                multiplier_enable = 1'b1;  valid = 1'b1;
            end
            4'd2: begin   // W2
                twiddle_real = W2_R;  twiddle_imag = W2_I;
                multiplier_enable = 1'b1;  valid = 1'b1;
            end
            4'd3: begin   // W3
                twiddle_real = W3_R;  twiddle_imag = W3_I;
                multiplier_enable = 1'b1;  valid = 1'b1;
            end
            4'd4: begin   // W4 = -j: rotate (coefficient shown for reference only)
                //twiddle_real = 16'sd0;  twiddle_imag = 16'sh8000;
                
                rotate_minus_j = 1'b1;  valid = 1'b1;
            end
            4'd6: begin   // W6
                twiddle_real = W6_R;  twiddle_imag = W6_I;
                multiplier_enable = 1'b1;  valid = 1'b1;
            end
            4'd9: begin   // W9
                twiddle_real = W9_R;  twiddle_imag = W9_I;
                multiplier_enable = 1'b1;  valid = 1'b1;
            end
            default: begin
                // invalid exponent: keep defaults (all zero)
            end
        endcase
    end

endmodule
