// FFT16 top integrating controller + datapath, with the loader gated by load_ready

module fft16_top (
    input  wire        clk,
    input  wire        rst,

    //Loader interface one sample per cycle,accepted while load_ready is high
    input  wire        ext_load_en,
    input  wire [3:0]  load_address,      // sample index n
    input  wire [31:0] load_data,         // {real, imag}

    //Run control
    input  wire        start,

    //Result readout
    input  wire [3:0]  out_index,         // output index n to read
    input  wire        read_done,
    output wire [31:0] readout_data,      // X[n], {real, imag}

    //Status
    output wire        load_ready,
    output wire        busy,
    output wire        done
);

    //Controller -> datapath control wires
    wire        stage_select;
    wire [1:0]  row_select;
    wire        read_enable;
    wire [1:0]  read_address;
    wire        mapper_enable;
    wire        load_temp;
    wire        process_enable;
    wire [1:0]  input_select;
    wire [3:0]  twiddle_exponent;
    wire [3:0]  mapper_write_address;
    wire        stage2_write;
    wire [1:0]  readout_bank;

    //The loader can only write while the controller is idle
    wire load_en = ext_load_en & load_ready;

    fft16_controller u_controller (
        .clk (clk), .rst (rst),
        .start (start),
        .out_index (out_index),
        .read_done (read_done),
        .load_ready (load_ready),
        .busy (busy),
        .done (done),
        .stage_select (stage_select),
        .row_select (row_select),
        .read_enable (read_enable),
        .read_address (read_address),
        .mapper_enable (mapper_enable),
        .load_temp (load_temp),
        .process_enable (process_enable),
        .input_select (input_select),
        .twiddle_exponent (twiddle_exponent),
        .mapper_write_address (mapper_write_address),
        .stage2_write (stage2_write),
        .readout_bank (readout_bank)
    );

    fft16_datapath u_datapath (
        .clk (clk), .rst (rst),
        .load_en (load_en),
        .load_address (load_address),
        .load_data (load_data),
        .stage_select (stage_select),
        .row_select (row_select),
        .read_enable (read_enable),
        .read_address (read_address),
        .mapper_enable (mapper_enable),
        .load_temp (load_temp),
        .process_enable (process_enable),
        .input_select (input_select),
        .twiddle_exponent (twiddle_exponent),
        .mapper_write_address (mapper_write_address),
        .stage2_write (stage2_write),
        .readout_bank (readout_bank),
        .readout_data (readout_data)
    );

endmodule