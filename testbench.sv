// Code your testbench here
// or browse Examples

`timescale 1ns/1ps

module tb_uart;

    reg clk;
    reg rst;
    reg tx_start;
    reg [7:0] tx_data;

    wire tx_serial;
    wire tx_busy;

    wire [7:0] rx_data;
    wire rx_valid;

    // Shared serial communication line
    wire serial_line;

    assign serial_line = tx_serial;

    // UART Transmitter
    uart_tx #(
        .CLKS_PER_BIT(8)
    ) transmitter (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy)
    );

    // UART Receiver
    uart_rx #(
        .CLKS_PER_BIT(8)
    ) receiver (
        .clk(clk),
        .rst(rst),
        .rx_serial(serial_line),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    // Clock generation: 10 ns period
    initial clk = 0;
    always #5 clk = ~clk;

    // Task to transmit and verify one byte
    task send_byte;
        input [7:0] data;
        begin
            @(negedge clk);
            tx_data = data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            wait(rx_valid == 1'b1);
            #1;

            if (rx_data == data)
                $display("PASS: TX=%h RX=%h",
                         data, rx_data);
            else
                $display("FAIL: TX=%h RX=%h",
                         data, rx_data);

            wait(tx_busy == 1'b0);
        end
    endtask

    initial begin

        $dumpfile("uart_wave.vcd");
        $dumpvars(0, tb_uart);

        rst = 1;
        tx_start = 0;
        tx_data = 0;

        repeat(3) @(negedge clk);
        rst = 0;

        $display("UART SIMULATION STARTED");

        send_byte(8'hA5);
        send_byte(8'h3C);
        send_byte(8'h00);
        send_byte(8'hFF);

        $display("UART SIMULATION COMPLETED");

        #50;
        $finish;

    end

endmodule
