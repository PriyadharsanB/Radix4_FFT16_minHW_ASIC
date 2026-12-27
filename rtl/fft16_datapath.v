// 16-point FFT datapath (wiring only; controller drives the control inputs)

module fft16_datapath (
    input  wire        clk,
    input  wire        rst,

    // linear time signal loading in serially
    input  wire        load_en,
    input  wire [3:0]  load_address,      // sample index n
    input  wire [31:0] load_data,         // {real, imag}

    // bank read control
    input  wire        stage_select,      // 0 = Stage 1, 1 = Stage 2
    input  wire [1:0]  row_select,        // Stage 1: group l
    input  wire        read_enable,
    input  wire [1:0]  read_address,      // Stage 2: index q / readout: n[1:0]

    // Interim mapper control for stg1 operation
    input  wire        mapper_enable,
    input  wire        load_temp,
    input  wire        process_enable,
    input  wire [1:0]  input_select,
    input  wire [3:0]  twiddle_exponent,
    input  wire [3:0]  mapper_write_address,   // {l, q}

    // Stage 2 write_all flag
    // address = read_address ... for stg2
    input  wire        stage2_write,

    // Result readout
    input  wire [1:0]  readout_bank,      // n[3:2]
    output reg  [31:0] readout_data
);

    // Wires

    // cross bank readout
    wire [31:0] bank0_read_data, bank1_read_data, bank2_read_data, bank3_read_data;

    // entire bank readout
    wire [31:0] row_read_data0, row_read_data1, row_read_data2, row_read_data3;

    // butterfly input data supply
    wire [31:0] sel0_data, sel1_data, sel2_data, sel3_data;

    // butterfly inputs (16 bits)
    wire signed [15:0] x0_real, x0_imag;
    wire signed [15:0] x1_real, x1_imag;
    wire signed [15:0] x2_real, x2_imag;
    wire signed [15:0] x3_real, x3_imag;

    // butterfly outputs (18 bits)
    wire signed [17:0] y0_real, y0_imag;
    wire signed [17:0] y1_real, y1_imag;
    wire signed [17:0] y2_real, y2_imag;
    wire signed [17:0] y3_real, y3_imag;

    // normalizer outputs (16 bits)
    wire signed [15:0] out0_real, out0_imag;
    wire signed [15:0] out1_real, out1_imag;
    wire signed [15:0] out2_real, out2_imag;
    wire signed [15:0] out3_real, out3_imag;

    // interim mapper write frame
    wire        map_we;
    wire [3:0]  map_addr;
    wire [31:0] map_data;

    // write router output frame
    wire [3:0]  bank_write_enable;
    wire [1:0]  bank_address;
    wire [31:0] bank0_write_data, bank1_write_data, bank2_write_data, bank3_write_data;

    // write-source selection frame
    reg        router_write_enable;
    reg [3:0]  router_write_address;
    reg [31:0] router_write_data;

    // ---------------- Read path: bank -> stage mux -> unpack -> butterfly ----------------
    stage_data_mux u_stage_mux (
        .stage_select    (stage_select),

        .row_read_data0  (row_read_data0),  
        .row_read_data1  (row_read_data1),
        .row_read_data2  (row_read_data2),  
        .row_read_data3  (row_read_data3),

        .bank0_read_data (bank0_read_data), 
        .bank1_read_data (bank1_read_data),
        .bank2_read_data (bank2_read_data), 
        .bank3_read_data (bank3_read_data),

        .sel0_data (sel0_data), 
        .sel1_data (sel1_data),
        .sel2_data (sel2_data), 
        .sel3_data (sel3_data)
    );

    intermediate_read_router u_read_router (
        .bank0_read_data (sel0_data),
        .bank1_read_data (sel1_data),
        .bank2_read_data (sel2_data),
        .bank3_read_data (sel3_data),

        .x0_real (x0_real), .x0_imag (x0_imag),
        .x1_real (x1_real), .x1_imag (x1_imag),
        .x2_real (x2_real), .x2_imag (x2_imag),
        .x3_real (x3_real), .x3_imag (x3_imag)
    );

    radix4_butterfly u_butterfly (
        .x0_real (x0_real), .x0_imag (x0_imag),
        .x1_real (x1_real), .x1_imag (x1_imag),
        .x2_real (x2_real), .x2_imag (x2_imag),
        .x3_real (x3_real), .x3_imag (x3_imag),

        .y0_real (y0_real), .y0_imag (y0_imag),
        .y1_real (y1_real), .y1_imag (y1_imag),
        .y2_real (y2_real), .y2_imag (y2_imag),
        .y3_real (y3_real), .y3_imag (y3_imag)
    );

    // ---------------- Stage 1 branch: butterfly -> interim mapper ----------------
    interim_mapper u_mapper (
        .clk (clk), .rst (rst),
        .enable (mapper_enable), 
        .load_temp (load_temp),
        .process_enable (process_enable), 
        .input_select (input_select),

        .y0_real (y0_real), .y0_imag (y0_imag),
        .y1_real (y1_real), .y1_imag (y1_imag),
        .y2_real (y2_real), .y2_imag (y2_imag),
        .y3_real (y3_real), .y3_imag (y3_imag),

        .twiddle_exponent (twiddle_exponent),
        .write_address    (mapper_write_address),
        .write_enable      (map_we),
        .write_address_out (map_addr),
        .write_data        (map_data)
    );

    // ---------------- Stage 2 branch: butterfly -> normalizer -> pack ----------------
    stage2_normalizer u_normalizer (
        .y0_real (y0_real), .y0_imag (y0_imag),
        .y1_real (y1_real), .y1_imag (y1_imag),
        .y2_real (y2_real), .y2_imag (y2_imag),
        .y3_real (y3_real), .y3_imag (y3_imag),

        .out0_real (out0_real), .out0_imag (out0_imag),
        .out1_real (out1_real), .out1_imag (out1_imag),
        .out2_real (out2_real), .out2_imag (out2_imag),
        .out3_real (out3_real), .out3_imag (out3_imag)
    );

    wire [31:0] stage2_data0 = {out0_real, out0_imag};
    wire [31:0] stage2_data1 = {out1_real, out1_imag};
    wire [31:0] stage2_data2 = {out2_real, out2_imag};
    wire [31:0] stage2_data3 = {out3_real, out3_imag};

    // Write-source selector (controller keeps these one-hot) 
    always @(*) begin
        router_write_enable = load_en | map_we | stage2_write;

        if (stage2_write) begin
            router_write_address = {2'b00, read_address};
            router_write_data    = map_data;      // unused in write-all mode
        end
        else if (load_en) begin
            router_write_address = {load_address[1:0], load_address[3:2]};
            router_write_data    = load_data;
        end
        else begin
            router_write_address = map_addr;
            router_write_data    = map_data;
        end
    end

    intermediate_write_router u_write_router (
        .write_enable  (router_write_enable),
        .write_all     (stage2_write),
        .write_address (router_write_address),
        .write_data    (router_write_data),

        .stage2_data0 (stage2_data0), 
        .stage2_data1 (stage2_data1),
        .stage2_data2 (stage2_data2), 
        .stage2_data3 (stage2_data3),

        .bank_write_enable (bank_write_enable),
        .bank_address      (bank_address),

        .bank0_write_data (bank0_write_data), 
        .bank1_write_data (bank1_write_data),
        .bank2_write_data (bank2_write_data), 
        .bank3_write_data (bank3_write_data)
    );

    // ---------------- The single store ----------------
    intermediate_register_bank u_bank (
        .clk (clk), .rst (rst),
        .bank_write_enable (bank_write_enable),
        .bank_address     (bank_address),

        .bank0_write_data (bank0_write_data), 
        .bank1_write_data (bank1_write_data),
        .bank2_write_data (bank2_write_data), 
        .bank3_write_data (bank3_write_data),

        .read_enable  (read_enable),
        .read_address (read_address),
        .row_select   (row_select),
        
        .bank0_read_data (bank0_read_data), 
        .bank1_read_data (bank1_read_data),
        .bank2_read_data (bank2_read_data), 
        .bank3_read_data (bank3_read_data),

        .row_read_data0  (row_read_data0),  
        .row_read_data1  (row_read_data1),
        .row_read_data2  (row_read_data2),  
        .row_read_data3  (row_read_data3)
    );

    // Readout:pick one bank from the crossbank read
    always @(*) begin
        case (readout_bank)
            2'd0:    readout_data = bank0_read_data;
            2'd1:    readout_data = bank1_read_data;
            2'd2:    readout_data = bank2_read_data;
            default: readout_data = bank3_read_data;
        endcase
    end

endmodule