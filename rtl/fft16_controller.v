// FFT16 controller  FSM,counters,Moore outputs

module fft16_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [3:0] out_index,
    input  wire       read_done,
    // sys status flags
    output reg        load_ready,
    output reg        busy,
    output reg        done,

    // Datapath controls
    output reg        stage_select,
    output reg  [1:0] row_select,
    output reg        read_enable,
    output reg  [1:0] read_address,
    output reg        mapper_enable,
    output reg        load_temp,
    output reg        process_enable,
    output reg  [1:0] input_select,
    output reg  [3:0] twiddle_exponent,
    output reg  [3:0] mapper_write_address,
    output reg        stage2_write,
    output reg  [1:0] readout_bank
);

    // States
    localparam IDLE = 3'd0;
    localparam S1_CAP = 3'd1;
    localparam S1_WR = 3'd2;
    localparam S2 = 3'd3;
    localparam DONE = 3'd4;

    reg [2:0] state;
    reg [1:0] l;     // Stage 1 group index
    reg [1:0] q;     // Stage 1 output index / Stage 2 column index

    // ---------------- State and counters ----------------
    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            l <= 2'd0;
            q <= 2'd0;
        end
        else begin
            case (state)

            /////////////////////////////////////////////////////////////////////////

                IDLE: begin
                    if (start) begin
                        l <= 2'd0;
                        q <= 2'd0;
                        state <= S1_CAP;
                    end
                end

            //////////////////////////////////////////////////////////////////////////    

                S1_CAP: begin
                    q <= 2'd0;
                    state <= S1_WR;
                end

            ///////////////////////////////////////////////////////////////////////////

                S1_WR: begin
                    if (q == 2'd3) begin
                        q <= 2'd0;
                        if (l == 2'd3)
                            state <= S2;
                        else begin
                            l <= l + 2'd1;
                            state <= S1_CAP;
                        end
                    end
                    else
                        q <= q + 2'd1;
                end

            ////////////////////////////////////////////////////////////////////////////

                S2: begin
                    if (q == 2'd3) begin
                        q <= 2'd0;
                        state <= DONE;
                    end
                    else
                        q <= q + 2'd1;
                end

            ////////////////////////////////////////////////////////////////////////////    

                DONE: begin
                    if (read_done)
                        state <= IDLE;
                end

                default: state <= IDLE;

            //////////////////////////////////////////////////////////////////////////////


            endcase
        end
    end

    // Output logic controller

    always @(*) begin
        // Defaults: everything off
        load_ready = 1'b0;
        busy = 1'b0;
        done = 1'b0;
        stage_select = 1'b0;
        row_select = 2'd0;
        read_enable = 1'b0;
        read_address = 2'd0;
        mapper_enable = 1'b0;
        load_temp = 1'b0;
        process_enable = 1'b0;
        input_select = 2'd0;
        twiddle_exponent = 4'd0;
        mapper_write_address = 4'd0;
        stage2_write = 1'b0;
        readout_bank = 2'd0;

        case (state)

        //////////////////////////////////////////////////////////////////////////////////////////

            IDLE: begin 
                load_ready = 1'b1;
            end

        /////////////////////////////////////////////////////////////////////////////////////////

            S1_CAP: begin
                busy = 1'b1;
                stage_select = 1'b0;
                row_select = l;
                read_enable = 1'b1;
                mapper_enable = 1'b1;
                load_temp = 1'b1;
            end

        /////////////////////////////////////////////////////////////////////////////////////////    

            S1_WR: begin
                busy = 1'b1;
                mapper_enable = 1'b1;
                process_enable = 1'b1;
                input_select = q;
                twiddle_exponent = {2'b00, l} * {2'b00, q};   // k = l * q for exponent gen
                mapper_write_address = {l, q};
            end

        ///////////////////////////////////////////////////////////////////////////////////////////

            S2: begin
                busy = 1'b1;
                stage_select = 1'b1;
                read_enable = 1'b1;
                read_address = q;
                stage2_write = 1'b1;
            end

        //////////////////////////////////////////////////////////////////////////////////////////////    

            DONE: begin
                done = 1'b1;
                read_enable = 1'b1;
                read_address = out_index[1:0];
                readout_bank = out_index[3:2];
            end

        /////////////////////////////////////////////////////////////////////////////////////////////

            default: begin
            end
        endcase
    end

endmodule