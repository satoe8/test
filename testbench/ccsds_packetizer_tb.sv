`timescale 1ns/1ps

module ccsds_packetizer_tb();
    // 1. Clock and Reset
    logic clk;
    logic n_rst;

    // 2. Inputs to the Packetizer
    logic [15:0] voter_data;
    logic [1:0] sys_health;
    logic trigger_send;

    // 3. Outputs from the Packetizer
    logic [7:0] packet_byte_out;
    logic busy;
    logic tx_en;

    // 4. Instantiate the Module Under Test
    ccsds_packetizer dut (
        .clk(clk),
        .n_rst(n_rst),
        .voter_data(voter_data),
        .sys_health(sys_health),
        .trigger_send(trigger_send),
        .packet_byte_out(packet_byte_out),
        .busy(busy),
        .tx_en(tx_en)
    );
    // 5. Clock Generation (100MHz)
    always #5 clk = ~clk;

    // 6. Test Procedure
    initial begin
        // Initialize
        clk = 0;
        n_rst = 0;
        voter_data = 16'hABCD;
        sys_health = 2'b10;
        trigger_send = 0;

        // Reset Sequence
        #20 n_rst = 1;
        #20;

        // Start Packet 1
        @(posedge clk);
        trigger_send = 1;
        @(posedge clk);
        trigger_send = 0;

        // Wait for packet to finish (Busy goes low)
        wait(busy == 0);
        #50;

        // Change data and send Packet 2
        voter_data = 16'h1234;
        sys_health = 2'b01;
        @(posedge clk);
        trigger_send = 1;
        @(posedge clk);
        trigger_send = 0;

        #200;
        $display("CCSDS Packetizer Test Complete.");
        $finish;
    end
endmodule
