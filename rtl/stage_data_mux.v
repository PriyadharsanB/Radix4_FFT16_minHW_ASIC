module stage_data_mux (
    input  wire stage_select,   // 0 = Stage 1, 1 = Stage 2

    // Stage 1: registers 0..3 of the selected bank
    input  wire [31:0] row_read_data0,
    input  wire [31:0] row_read_data1,
    input  wire [31:0] row_read_data2,
    input  wire [31:0] row_read_data3,

    // Stage 2: register q of each bank
    input  wire [31:0] bank0_read_data,
    input  wire [31:0] bank1_read_data,
    input  wire [31:0] bank2_read_data,
    input  wire [31:0] bank3_read_data,

    // To intermediate_read_router
    output wire [31:0] sel0_data,
    output wire [31:0] sel1_data,
    output wire [31:0] sel2_data,
    output wire [31:0] sel3_data
);

    assign sel0_data = stage_select ? bank0_read_data : row_read_data0;
    assign sel1_data = stage_select ? bank1_read_data : row_read_data1;
    assign sel2_data = stage_select ? bank2_read_data : row_read_data2;
    assign sel3_data = stage_select ? bank3_read_data : row_read_data3;

endmodule