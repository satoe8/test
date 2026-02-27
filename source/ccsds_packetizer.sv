// CCSDS 133.0-B-2 Space Packet Protocol Implementation
// serializes the voter data into a standard 6-byte header + payload.
// Missing code: trigger_send for FSM (seperate file (in the creation)) that detects when new data is ready from your sensors or when a timer hits a certain value (e.g., "Send one packet every 100ms").
// Missing feature: The current FSM assumes the receiver is always ready. In a professional design, you would add an input logic ready signal. The FSM would stay in a state until ready is high.

`timescale 1ns/1ps

module ccsds_packetizer #(
    parameter logic [10:0] APID = 11'h123, // APID: Application Process Identifier (defined 11 bits)
    parameter DATA_WIDTH = 16
)(
    input  logic clk,
    input  logic n_rst,
    input  logic [DATA_WIDTH-1:0] voter_data, // result from arbitrationvoter.sv
    input  logic [1:0] sys_health, // system health state from arbitrationvoter.sv
    input  logic trigger_send, // Pulse to start packet transmission (starts FSM)
    output logic [7:0] packet_byte_out, // The 8-bit output stream (Octets)
    output logic busy, // High while a packet is in flight
    output logic tx_en // Tells downstream logic data is valid
);

    // FSM States
    typedef enum logic [3:0] {
        IDLE     = 4'd0,
        HDR_0    = 4'd1, // Version, Type, SecHdr, APID[10:8]
        HDR_1    = 4'd2, // APID[7:0]
        HDR_2    = 4'd3, // SeqFlags[1:0], SeqCount[13:8]
        HDR_3    = 4'd4, // SeqCount[7:0]
        HDR_4    = 4'd5, // Length High Byte
        HDR_5    = 4'd6, // Length Low Byte
        DATA_H   = 4'd7, // Voter Data MSB
        DATA_L   = 4'd8, // Voter Data LSB
        HEALTH   = 4'd9  // System Health Byte
    } state_t;

    state_t state;
    logic [13:0] seq_count; // incrementing counter (sec 4.1.3.4)

    // Packet Length Calculation (CCSDS 4.1.2.6)
    // Formula: (Total Data Octets - 1). 
    // We have 2 bytes (data) + 1 byte (health), so, 3 octets. 3 - 1 = 2.
    localparam logic [15:0] PKT_LEN = 16'd2; 

    always_ff @(posedge clk or negedge n_rst) begin
        if (!n_rst) begin
            state <= IDLE;
            seq_count <= '0;
            packet_byte_out <= '0;
            busy <= 1'b0;
            tx_en <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    busy <= 1'b0;
                    tx_en <= 1'b0;
                    if (trigger_send) begin
                        state <= HDR_0;
                        busy  <= 1'b1;
                    end
                end

                // Header Byte 0: [Ver:3][Type:1][SecHdr:1][APID:3 of 11]
                HDR_0: begin
                    packet_byte_out <= {3'b000, 1'b0, 1'b0, APID[10:8]};
                    tx_en <= 1'b1;
                    state <= HDR_1;
                end

                // Header Byte 1: [APID: 8 of 11]
                HDR_1: begin
                    packet_byte_out <= APID[7:0];
                    state <= HDR_2;
                end

                // Header Byte 2: [SeqFlags:2][SeqCount: 6 of 14]
                HDR_2: begin
                    packet_byte_out <= {2'b11, seq_count[13:8]}; // 2'b11 = Unsegmented
                    state <= HDR_3;
                end

                // Header Byte 3: [SeqCount: 8 of 14]
                HDR_3: begin
                    packet_byte_out <= seq_count[7:0];
                    state <= HDR_4;
                end

                // Header Byte 4 & 5: Length (C-1)
                HDR_4: begin
                    packet_byte_out <= PKT_LEN[15:8];
                    state <= HDR_5;
                end

                HDR_5: begin
                    packet_byte_out <= PKT_LEN[7:0];
                    state <= DATA_H;
                end

                // Payload Bytes
                DATA_H: begin
                    packet_byte_out <= voter_data[15:8];
                    state <= DATA_L;
                end

                DATA_L: begin
                    packet_byte_out <= voter_data[7:0];
                    state <= HEALTH;
                end

                HEALTH: begin
                    packet_byte_out <= {6'b0, sys_health};
                    seq_count <= seq_count + 1; // incrememebt for next packet
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
