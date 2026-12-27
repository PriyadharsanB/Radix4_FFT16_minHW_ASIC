
module intermediate_read_router (

    // Inputs from intermediate register banks
    input wire [31:0] bank0_read_data,
    input wire [31:0] bank1_read_data,
    input wire [31:0] bank2_read_data,
    input wire [31:0] bank3_read_data,

    // Stage 2 butterfly inputs
    output wire signed [15:0] x0_real,
    output wire signed [15:0] x0_imag,

    output wire signed [15:0] x1_real,
    output wire signed [15:0] x1_imag,

    output wire signed [15:0] x2_real,
    output wire signed [15:0] x2_imag,

    output wire signed [15:0] x3_real,
    output wire signed [15:0] x3_imag

);

    // Bank 0 -> Butterfly input 0
    assign x0_real = bank0_read_data[31:16];
    assign x0_imag = bank0_read_data[15:0];

    // Bank 1 -> Butterfly input 1
    assign x1_real = bank1_read_data[31:16];
    assign x1_imag = bank1_read_data[15:0];

    // Bank 2 -> Butterfly input 2
    assign x2_real = bank2_read_data[31:16];
    assign x2_imag = bank2_read_data[15:0];

    // Bank 3 -> Butterfly input 3
    assign x3_real = bank3_read_data[31:16];
    assign x3_imag = bank3_read_data[15:0];

endmodule
