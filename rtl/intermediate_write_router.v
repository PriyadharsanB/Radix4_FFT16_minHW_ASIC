// Intermediate write router (Verilog-2001, combinational)
// Single-word write : write_address[3:2] = bank, write_address[1:0] = register
// Write-all (Stage 2): all four banks written at register write_address[1:0],
//                      each with its own data word

module intermediate_write_router (
    input  wire        write_enable,
    input  wire        write_all,          // 1 = write all four banks at once
    input  wire [3:0]  write_address,
    input  wire [31:0] write_data,         // single-word write data

    // Stage 2 results, one per bank (packed {real, imag})
    input  wire [31:0] stage2_data0,
    input  wire [31:0] stage2_data1,
    input  wire [31:0] stage2_data2,
    input  wire [31:0] stage2_data3,

    output reg  [3:0]  bank_write_enable,
    output wire [1:0]  bank_address,
    output wire [31:0] bank0_write_data,
    output wire [31:0] bank1_write_data,
    output wire [31:0] bank2_write_data,
    output wire [31:0] bank3_write_data
);

    assign bank_address = write_address[1:0];

    // Data steering: Stage 2 gives each bank its own word,
    // otherwise the same word goes to all banks (the enable picks the bank)
    assign bank0_write_data = write_all ? stage2_data0 : write_data;
    assign bank1_write_data = write_all ? stage2_data1 : write_data;
    assign bank2_write_data = write_all ? stage2_data2 : write_data;
    assign bank3_write_data = write_all ? stage2_data3 : write_data;

    always @(*) begin
        bank_write_enable = 4'b0000;
        if (write_enable) begin
            if (write_all)
                bank_write_enable = 4'b1111;
            else begin
                case (write_address[3:2])
                    2'b00:   bank_write_enable = 4'b0001;
                    2'b01:   bank_write_enable = 4'b0010;
                    2'b10:   bank_write_enable = 4'b0100;
                    default: bank_write_enable = 4'b1000;
                endcase
            end
        end
    end

endmodule