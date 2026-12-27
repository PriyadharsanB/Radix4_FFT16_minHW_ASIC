// Module : radix4_butterfly
// Purpose: Combinational radix-4 butterfly (no scaling, rounding, saturation)
// Inputs : 4 complex samples, 16-bit signed Q3.12 real/imag components
// Outputs: 4 complex results, 18-bit signed real/imag components
// A = x0 + x2        B = x1 + x3
// C = x0 - x2        D = x1 - x3
// Y0 = A + B
// Y1 = C - jD   ->  real = C_r + D_i,  imag = C_i - D_r
// Y2 = A - B
// Y3 = C + jD   ->  real = C_r - D_i,  imag = C_i + D_r
// purely combinational (no clk/rst/valid/enable).

module radix4_butterfly (
    // x(l)
    input  wire signed [15:0] x0_real,
    input  wire signed [15:0] x0_imag,
    // x(l+4)
    input  wire signed [15:0] x1_real,
    input  wire signed [15:0] x1_imag,
    // x(l+8)
    input  wire signed [15:0] x2_real,
    input  wire signed [15:0] x2_imag,
    // x(l+12)
    input  wire signed [15:0] x3_real,
    input  wire signed [15:0] x3_imag,

    // B(0)
    output wire signed [17:0] y0_real,
    output wire signed [17:0] y0_imag,
    // B(1)
    output wire signed [17:0] y1_real,
    output wire signed [17:0] y1_imag,
    // B(2)
    output wire signed [17:0] y2_real,
    output wire signed [17:0] y2_imag,
    // B(3)
    output wire signed [17:0] y3_real,
    output wire signed [17:0] y3_imag
);

    // Explicit sign extension of inputs to 17 bits
    wire signed [16:0] x0r = {x0_real[15], x0_real};
    wire signed [16:0] x0i = {x0_imag[15], x0_imag};
    wire signed [16:0] x1r = {x1_real[15], x1_real};
    wire signed [16:0] x1i = {x1_imag[15], x1_imag};
    wire signed [16:0] x2r = {x2_real[15], x2_real};
    wire signed [16:0] x2i = {x2_imag[15], x2_imag};
    wire signed [16:0] x3r = {x3_real[15], x3_real};
    wire signed [16:0] x3i = {x3_imag[15], x3_imag};

    // Stage 1: pairwise sums/differences (17 bits, no overflow possible)
    wire signed [16:0] a_real = x0r + x2r;
    wire signed [16:0] a_imag = x0i + x2i;

    wire signed [16:0] b_real = x1r + x3r;
    wire signed [16:0] b_imag = x1i + x3i;

    wire signed [16:0] c_real = x0r - x2r;
    wire signed [16:0] c_imag = x0i - x2i;

    wire signed [16:0] d_real = x1r - x3r;
    wire signed [16:0] d_imag = x1i - x3i;

    // Explicit sign extension of intermediates to 18 bits
    wire signed [17:0] ar = {a_real[16], a_real};
    wire signed [17:0] ai = {a_imag[16], a_imag};
    wire signed [17:0] br = {b_real[16], b_real};
    wire signed [17:0] bi = {b_imag[16], b_imag};
    wire signed [17:0] cr = {c_real[16], c_real};
    wire signed [17:0] ci = {c_imag[16], c_imag};
    wire signed [17:0] dr = {d_real[16], d_real};
    wire signed [17:0] di = {d_imag[16], d_imag};

    // Stage 2: final butterfly outputs (18 bits)
    // Multiplication by +/-j is done by swapping components and sign changes.
    assign y0_real = ar + br;
    assign y0_imag = ai + bi;

    assign y1_real = cr + di;   // C - jD
    assign y1_imag = ci - dr;

    assign y2_real = ar - br;
    assign y2_imag = ai - bi;

    assign y3_real = cr - di;   // C + jD
    assign y3_imag = ci + dr;

endmodule
