module intermediate_register_bank (
    input  wire        clk,
    input  wire        rst,

    // Write interface
    input  wire [3:0]  bank_write_enable,
    input  wire [1:0]  bank_address,
    input  wire [31:0] bank0_write_data,
    input  wire [31:0] bank1_write_data,
    input  wire [31:0] bank2_write_data,
    input  wire [31:0] bank3_write_data,

    // Read interface
    input  wire        read_enable,
    input  wire [1:0]  read_address,   // cross-bank read (Stage 2, final readout)
    input  wire [1:0]  row_select,     // whole-bank read (Stage 1)

    // Cross-bank read outputs: register [read_address] of each bank
    output reg  [31:0] bank0_read_data,
    output reg  [31:0] bank1_read_data,
    output reg  [31:0] bank2_read_data,
    output reg  [31:0] bank3_read_data,

    // Whole-bank read outputs: registers 0..3 of bank [row_select]
    output reg  [31:0] row_read_data0,
    output reg  [31:0] row_read_data1,
    output reg  [31:0] row_read_data2,
    output reg  [31:0] row_read_data3
);

    // 1. Four register banks

    reg [31:0] bank0 [0:3];
    reg [31:0] bank1 [0:3];
    reg [31:0] bank2 [0:3];
    reg [31:0] bank3 [0:3];

    integer i;

    // 2. Synchronous reset and write operation
    // Each bank has its own write data

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 4; i = i + 1) begin
                bank0[i] <= 32'd0;
                bank1[i] <= 32'd0;
                bank2[i] <= 32'd0;
                bank3[i] <= 32'd0;
            end
        end
        else begin
            if (bank_write_enable[0])
                bank0[bank_address] <= bank0_write_data;
            if (bank_write_enable[1])
                bank1[bank_address] <= bank1_write_data;
            if (bank_write_enable[2])
                bank2[bank_address] <= bank2_write_data;
            if (bank_write_enable[3])
                bank3[bank_address] <= bank3_write_data;
        end
    end

    // 3. Combinational reads (both ports gated by read_enable)

    always @(*) begin

        bank0_read_data = 32'd0;
        bank1_read_data = 32'd0;
        bank2_read_data = 32'd0;
        bank3_read_data = 32'd0;

        row_read_data0  = 32'd0;
        row_read_data1  = 32'd0;
        row_read_data2  = 32'd0;
        row_read_data3  = 32'd0;

        if (read_enable) begin

            // Cross-bank read: same register index in all four banks
            bank0_read_data = bank0[read_address];
            bank1_read_data = bank1[read_address];
            bank2_read_data = bank2[read_address];
            bank3_read_data = bank3[read_address];

            // Whole-bank read: all four registers of one bank
            case (row_select)
                2'd0: begin
                    row_read_data0 = bank0[0];
                    row_read_data1 = bank0[1];
                    row_read_data2 = bank0[2];
                    row_read_data3 = bank0[3];
                end
                2'd1: begin
                    row_read_data0 = bank1[0];
                    row_read_data1 = bank1[1];
                    row_read_data2 = bank1[2];
                    row_read_data3 = bank1[3];
                end
                2'd2: begin
                    row_read_data0 = bank2[0];
                    row_read_data1 = bank2[1];
                    row_read_data2 = bank2[2];
                    row_read_data3 = bank2[3];
                end
                default: begin
                    row_read_data0 = bank3[0];
                    row_read_data1 = bank3[1];
                    row_read_data2 = bank3[2];
                    row_read_data3 = bank3[3];
                end
            endcase

        end

    end

endmodule