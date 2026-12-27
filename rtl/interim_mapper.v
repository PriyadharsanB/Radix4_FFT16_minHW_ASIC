// Simple interim mapper (Verilog-2001)
// Stores 4 butterfly outputs, picks one, applies the twiddle operation
// (multiply / bypass / -j rotate), normalizes by 1/4 and outputs 16-bit data.
//
// Needs: twiddle_engine.v and complex_twiddle_multiplier.v (simple version,
//        fixed shift of 17 = includes the Stage 1 divide-by-4)

module interim_mapper (
    input  wire       clk,
    input  wire       rst,
    input  wire       enable,
    input  wire       load_temp,
    input  wire       process_enable,
    input  wire [1:0] input_select,

    input  wire signed [17:0] y0_real, y0_imag,
    input  wire signed [17:0] y1_real, y1_imag,
    input  wire signed [17:0] y2_real, y2_imag,
    input  wire signed [17:0] y3_real, y3_imag,

    input  wire [3:0]  twiddle_exponent,
    input  wire [3:0]  write_address,

    output wire        write_enable,
    output wire [3:0]  write_address_out,
    output wire [31:0] write_data
);

    // 1. Temporary registers (Temp0..Temp3)

    reg signed [17:0] t0_r, t0_i;
    reg signed [17:0] t1_r, t1_i;
    reg signed [17:0] t2_r, t2_i;
    reg signed [17:0] t3_r, t3_i;

    always @(posedge clk) begin
        if (rst) begin
            t0_r <= 0; t0_i <= 0;
            t1_r <= 0; t1_i <= 0;
            t2_r <= 0; t2_i <= 0;
            t3_r <= 0; t3_i <= 0;
        end else if (enable && load_temp) begin
            t0_r <= y0_real; t0_i <= y0_imag;
            t1_r <= y1_real; t1_i <= y1_imag;
            t2_r <= y2_real; t2_i <= y2_imag;
            t3_r <= y3_real; t3_i <= y3_imag;
        end
    end

    // 2. 4-to-1 input selector
    reg signed [17:0] sel_r, sel_i;

    always @(*) begin
        case (input_select)
            2'b00: begin sel_r = t0_r; sel_i = t0_i; end
            2'b01: begin sel_r = t1_r; sel_i = t1_i; end
            2'b10: begin sel_r = t2_r; sel_i = t2_i; end
            default: begin sel_r = t3_r; sel_i = t3_i; end
        endcase
    end

    // 3. Twiddle engine
    wire signed [15:0] tw_r, tw_i;
    wire mult_en, bypass, rot_mj, valid;

    twiddle_engine u_twiddle (
        .exponent          (twiddle_exponent),
        .twiddle_real      (tw_r),
        .twiddle_imag      (tw_i),
        .multiplier_enable (mult_en),
        .bypass            (bypass),
        .rotate_minus_j    (rot_mj),
        .valid             (valid)
    );

    // 4. Complex multiplier
    //    Multiplier shifts by 17 (15 Q-format + 2 for /4), so its output is
    //    already normalized: one rounding, one saturation, Q3.12.

    wire signed [15:0] mult_r, mult_i;

    complex_twiddle_multiplier u_mult (
        .data_real    (sel_r),
        .data_imag    (sel_i),
        .twiddle_real (tw_r),
        .twiddle_imag (tw_i),
        .result_real  (mult_r),
        .result_imag  (mult_i)
    );

    // 5. Bypass / -j rotation, then /4 with rounding and saturation
    // 19 bits are used because -(-131072) does not fit in 18 bits

    wire signed [18:0] ext_r = {sel_r[17], sel_r};
    wire signed [18:0] ext_i = {sel_i[17], sel_i};

    wire signed [18:0] pre_r = bypass ? ext_r :  ext_i;   // rotate: real =  imag
    wire signed [18:0] pre_i = bypass ? ext_i : -ext_r;   // rotate: imag = -real

    function signed [15:0] div4_sat;
        input signed [18:0] v;
        reg   signed [18:0] r;
        begin
            if (v >= 0)
                r = (v + 2) >>> 2;   // +0.5 then divide by 4
            else
                r = (v + 1) >>> 2;   // ties go away from zero
            if (r > 32767)
                div4_sat = 16'sh7FFF;
            else if (r < -32768)
                div4_sat = 16'sh8000;
            else
                div4_sat = r[15:0];
        end
    endfunction

    // 6. Result selection
    reg signed [15:0] res_r, res_i;

    always @(*) begin
        if (mult_en) begin
            res_r = mult_r;   // multiplier output is already divided by 4
            res_i = mult_i;
        end else if (bypass || rot_mj) begin
            res_r = div4_sat(pre_r);
            res_i = div4_sat(pre_i);
        end else begin
            res_r = 16'sd0;
            res_i = 16'sd0;
        end
    end

    // 7. Output interface
    assign write_enable = enable & process_enable & valid;
    assign write_address_out = write_address;
    assign write_data = {res_r, res_i};

endmodule
