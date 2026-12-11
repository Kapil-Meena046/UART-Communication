// Code your design here

`timescale 1ns/1ps

// ==========================================
// UART TRANSMITTER
// ==========================================

module uart_tx #(
    parameter CLKS_PER_BIT = 8
)(
    input clk,
    input rst,
    input tx_start,
    input [7:0] tx_data,
    output reg tx_serial,
    output wire tx_busy
);

    localparam IDLE  = 2'b00;
    localparam START = 2'b01;
    localparam DATA  = 2'b10;
    localparam STOP  = 2'b11;

    reg [1:0] state;
    reg [7:0] tx_shift;
    integer clk_count;
    integer bit_index;

    assign tx_busy = (state != IDLE);

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            tx_serial <= 1'b1;
            tx_shift <= 8'b0;
            clk_count <= 0;
            bit_index <= 0;
        end
        else begin
            case (state)

                IDLE: begin
                    tx_serial <= 1'b1;
                    clk_count <= 0;
                    bit_index <= 0;

                    if (tx_start) begin
                        tx_shift <= tx_data;
                        state <= START;
                    end
                end

                START: begin
                    tx_serial <= 1'b0;

                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        bit_index <= 0;
                        tx_serial <= tx_shift[0];
                        state <= DATA;
                    end
                    else
                        clk_count <= clk_count + 1;
                end

                DATA: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;

                        if (bit_index == 7) begin
                            tx_serial <= 1'b1;
                            state <= STOP;
                        end
                        else begin
                            bit_index <= bit_index + 1;
                            tx_serial <= tx_shift[bit_index+1];
                        end
                    end
                    else
                        clk_count <= clk_count + 1;
                end

                STOP: begin
                    tx_serial <= 1'b1;

                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        state <= IDLE;
                    end
                    else
                        clk_count <= clk_count + 1;
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule


// ==========================================
// UART RECEIVER
// ==========================================

module uart_rx #(
    parameter CLKS_PER_BIT = 8
)(
    input clk,
    input rst,
    input rx_serial,
    output reg [7:0] rx_data,
    output reg rx_valid
);

    localparam IDLE  = 2'b00;
    localparam START = 2'b01;
    localparam DATA  = 2'b10;
    localparam STOP  = 2'b11;

    reg [1:0] state;
    reg rx_meta, rx_sync;
    integer clk_count;
    integer bit_index;

    // Two-stage input synchronizer
    always @(posedge clk) begin
        if (rst) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end
        else begin
            rx_meta <= rx_serial;
            rx_sync <= rx_meta;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            clk_count <= 0;
            bit_index <= 0;
            rx_data <= 8'b0;
            rx_valid <= 1'b0;
        end
        else begin
            rx_valid <= 1'b0;

            case (state)

                IDLE: begin
                    clk_count <= 0;
                    bit_index <= 0;

                    if (rx_sync == 1'b0)
                        state <= START;
                end

                START: begin
                    if (clk_count == (CLKS_PER_BIT/2)-1) begin
                        clk_count <= 0;

                        if (rx_sync == 1'b0)
                            state <= DATA;
                        else
                            state <= IDLE;
                    end
                    else
                        clk_count <= clk_count + 1;
                end

                DATA: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        rx_data[bit_index] <= rx_sync;

                        if (bit_index == 7) begin
                            bit_index <= 0;
                            state <= STOP;
                        end
                        else
                            bit_index <= bit_index + 1;
                    end
                    else
                        clk_count <= clk_count + 1;
                end

                STOP: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        state <= IDLE;

                        if (rx_sync == 1'b1)
                            rx_valid <= 1'b1;
                    end
                    else
                        clk_count <= clk_count + 1;
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule
