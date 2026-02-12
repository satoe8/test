//Author: SangJin Lee lee4727
/*Features: Sorting algorithm for N-redundant voting/
The propagation delay of the combinational circuit must be within one system clock cycle.
When N >= 7, we might need something other than bubble sort to secure timing margins.
I've also put sequential version of it for that case.. (FSM method that performs sorting one step per clock)
Standard (50 ms) and sensor cycle (60-240 ms) are easily accommodated within FPGA.
*/

//SV Module
 
module sorter #(parameter N = 5, parameter DATA_WIDTH = 16)
(
    input logic signed [DATA_WIDTH-1:0] data_in [N],
    output logic signed [DATA_WIDTH-1:0] data_out [N]
);
    always_comb begin
        logic signed [DATA_WIDTH-1:0] temp_arr [N];
        temp_arr = data_in;

        for (int i = 0; i < N; i++) begin
            for (int j = 0; j < N - 1 - i; j++) 
            begin
                if (temp_arr[j] > temp_arr[j+1]) 
                begin
                    logic signed [DATA_WIDTH-1:0] temp;
                    temp = temp_arr[j];
                    temp_arr[j] = temp_arr[j+1];
                    temp_arr[j+1] = temp;
                end
            end
        end

        data_out = temp_arr;
    end
endmodule
/*
module sequential_sorter #(parameter N = 5, parameter DATA_WIDTH = 16)
(
    input logic clk,
    input logic rst_n,
    input logic start,   
    input logic signed [DATA_WIDTH-1:0] data_in [N],
    output logic signed [DATA_WIDTH-1:0] data_out [N],
    output logic done
);

    typedef enum logic [1:0] {IDLE, SORTING, FINISH} state_t;
    state_t state;

    logic signed [DATA_WIDTH-1:0] temp_arr [N];
    integer i, j;

    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) 
        begin
            state <= IDLE;
            done  <= 1'b0;
            i <= 0;
            j <= 0;
            for (int k = 0; k < N; k++) data_out[k] <= 0
        end 
        
        else 
        begin
            case (state)
                IDLE: 
                begin
                    done <= 1'b0;
                    if (start) begin
                        temp_arr <= data_in;  // copy input data
                        i <= 0;
                        j <= 0;
                        state <= SORTING;
                    end
                end

                SORTING: 
                begin
                    // Bubble sort logic. 1 swap for 1 clk
                    if (temp_arr[j] > temp_arr[j+1]) 
                    begin
                        temp_arr[j]   <= temp_arr[j+1];
                        temp_arr[j+1] <= temp_arr[j];
                    end

                    // indexing
                    if (j < N - 2 - i) 
                    begin
                        j <= j + 1;
                    end 
                    else 
                    begin
                        j <= 0;
                        if (i < N - 2) 
                        begin
                            i <= i + 1;
                        end 
                        else 
                        begin
                            state <= FINISH;
                        end
                    end
                end

                FINISH: 
                begin
                    data_out <= temp_arr;
                    done     <= 1'b1;
                    state    <= IDLE;
                end
            endcase
        end
    end
endmodule