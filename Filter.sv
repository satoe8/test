//Author: SangJin Lee lee4727
/*Features: First and second order filtering + Bounds check filtering
Initially, I simply built it using combinational logic, but since the diagram showed it as an FSM, I also created an FSM version. 
The downside of the FSM version is that as the number of channels increases (the sensor count scales), the computational clock frequency can increase, 
and variable delays can occur in data input and output. Instead, I searched online and applied the concepts of Resource Sharing and Time-Multiplexing, 
which I heard can significantly save space. From what I understand, a single ALU is controlled by an FSM (state machine) that iterates through multi-channel data and calculates.

The combinational logic module I initially created could have advantages in performance and deterministic timing. 
I also learned about loop unrolling and the fully parallel datapath and tried it out. It is that independent hardware can be assigned to each channel without an FSM. 
Unlike an FSM, the result can always be output simultaneously with a single clock cycle regardless of channel size, 
and it seems that synchronization with logic such as a voter will be easy. However, the tradeoff is that it will likely take up a bit more space.

I think it is safer to use FSM so I commented out the initial combinational logic versions.
*/


module first_order_filter #(
    parameter SIZE = 3,
    parameter DATA_WIDTH = 16,
    parameter logic [DATA_WIDTH-1:0] THRESHOLD = 16'h0100 // This can be changed.. 
)(
    input  logic clk, n_rst,
    input  logic signed [DATA_WIDTH-1:0] data_in [SIZE],
    input  logic sample_ready,
    output logic [SIZE-1:0] fault_flag,
    output logic ready_for_next // FSM state signal
);
    typedef enum logic [1:0] {IDLE, PROCESS} state_t;
    state_t state;

    logic [$clog2(SIZE):0] idx; // index counter for channels
    
    // Registor array for states
    logic signed [DATA_WIDTH-1:0] latched_data [SIZE];
    logic signed [DATA_WIDTH-1:0] prev_data [SIZE];
    logic signed [DATA_WIDTH-1:0] prev_slope [SIZE]; // for 1st prediction
    logic signed [DATA_WIDTH-1:0] current_val, past_val, past_slope;
    logic signed [DATA_WIDTH-1:0] calc_slope, calc_prediction, calc_residual;
    logic calc_fault;

    // MUX to ALU (data for current idx)
    assign current_val = latched_data[idx];
    assign past_val = prev_data[idx];
    assign past_slope = prev_slope[idx];

    // 1st filter calc
    assign calc_prediction = past_val + past_slope; 
    assign calc_slope = current_val - past_val; 
    
    assign calc_residual = (current_val > calc_prediction) ? (current_val - calc_prediction) : (calc_prediction - current_val);
                             
    assign calc_fault = (calc_residual > THRESHOLD);

    // FSM control
    always_ff @(posedge clk or negedge n_rst) begin
        if (!n_rst) begin
            state <= IDLE;
            idx <= '0;
            fault_flag <= '0;
            ready_for_next <= 1'b1;
            for (int i=0; i<SIZE; i++) begin
                prev_data[i] <= '0;
                prev_slope[i] <= '0;
            end
        end else begin
            case (state)
                IDLE: begin
                    if (sample_ready) begin
                        // Input data latch: prevent change in data while calc
                        for (int i=0; i<SIZE; i++) latched_data[i] <= data_in[i];
                        
                        state <= PROCESS;
                        idx <= '0;
                        ready_for_next <= 1'b0; // Busy system
                    end
                end
                
                PROCESS: begin
                    // ALU calc result to registor of current channel
                    fault_flag[idx] <= calc_fault;
                    prev_data[idx]  <= current_val;
                    prev_slope[idx] <= calc_slope;

                    if (idx == SIZE - 1) begin
                        state <= IDLE;       
                        ready_for_next <= 1'b1;
                    end else begin
                        idx <= idx + 1;      // To next channel
                    end
                end
                
                default: state <= IDLE;
            endcase
        end
    end
endmodule


/* module first_order_filter #(
    parameter SIZE = 3,
    parameter DATA_WIDTH = 16,
    parameter logic [DATA_WIDTH-1:0] THRESHOLD = 16'h0100
)(
    input  logic clk, n_rst,
    input  logic signed [DATA_WIDTH-1:0] data_in [SIZE],
    input  logic sample_valid,
    output logic [SIZE-1:0] fault_flag
);
    // register array for previous data for each channels
    logic signed [DATA_WIDTH-1:0] prev_data [SIZE];
    logic signed [DATA_WIDTH-1:0] prev_slope [SIZE];

    always_ff @(posedge clk or negedge n_rst) begin
        if (!n_rst) begin
            fault_flag <= '0;
            for (int i = 0; i < SIZE; i++) begin 
                prev_data[i]  <= '0;
                prev_slope[i] <= '0;
            end
        end else if (sample_valid) begin
            // hardware * numberof SIZE created when synthesized (for in always_ff)
            for (int i = 0; i < SIZE; i++) begin
                // calculated within clk cycle
                logic signed [DATA_WIDTH-1:0] current_val, past_val, past_slope;
                logic signed [DATA_WIDTH-1:0] calc_slope, calc_prediction, calc_residual;
                
                current_val = data_in[i];
                past_val    = prev_data[i];
                past_slope  = prev_slope[i];

                calc_prediction = past_val + past_slope;
                calc_slope      = current_val - past_val;
                
                calc_residual   = (current_val > calc_prediction) ? 
                                  (current_val - calc_prediction) : 
                                  (calc_prediction - current_val);

                // Deterministic Output...
                // Simultaneous update of the fault_flag for all channels. next rising clk edge.
                fault_flag[i] <= (calc_residual > THRESHOLD);
                
                // Update
                prev_data[i]  <= current_val;
                prev_slope[i] <= calc_slope;
            end
        end
    end
endmodule */

module second_order_filter #(
    parameter SIZE = 3,
    parameter DATA_WIDTH = 16,
    parameter logic [DATA_WIDTH-1:0] ACCEL_THRESHOLD = 16'h0080
)(
    input  logic clk, n_rst,
    input  logic signed [DATA_WIDTH-1:0] data_in [SIZE],
    input  logic sample_ready,
    output logic [SIZE-1:0] secondordflag,
    output logic ready_for_next // handshake with outer system
);
    typedef enum logic {IDLE, PROCESS} state_t;
    state_t state;

    logic [$clog2(SIZE):0] idx; // Index for channels
    
    logic signed [DATA_WIDTH-1:0] latched_data [SIZE];
    logic signed [DATA_WIDTH-1:0] p1 [SIZE];
    logic signed [DATA_WIDTH-1:0] p2 [SIZE];

    logic signed [DATA_WIDTH-1:0] current_val, p1_val, p2_val;
    logic signed [DATA_WIDTH-1:0] calc_vel, calc_accel, calc_pred, calc_res;
    logic calc_fault;

    assign current_val = latched_data[idx];
    assign p1_val      = p1[idx];
    assign p2_val      = p2[idx];

    // 2nd filter calc
    assign calc_vel    = p1_val - p2_val;
    assign calc_accel  = (current_val - p1_val) - calc_vel;
    assign calc_pred   = p1_val + calc_vel + (calc_accel >>> 1); // Second-order extrapolation
    
    assign calc_res    = (current_val > calc_pred) ? (current_val - calc_pred) : (calc_pred - current_val);
    assign calc_fault  = (calc_res > ACCEL_THRESHOLD);

    // FSM
    always_ff @(posedge clk or negedge n_rst) begin
        if (!n_rst) begin
            state <= IDLE;
            idx <= '0;
            secondordflag <= '0;
            ready_for_next <= 1'b1;
            for(int i=0; i<SIZE; i++) begin
                p1[i] <= '0;
                p2[i] <= '0;
                latched_data[i] <= '0;
            end
        end else begin
            case (state)
                IDLE: begin
                    if (sample_ready) begin
                        // latch
                        for (int i=0; i<SIZE; i++) latched_data[i] <= data_in[i];
                        
                        state <= PROCESS;
                        idx <= '0;
                        ready_for_next <= 1'b0;
                    end
                end
                
                PROCESS: begin
                    // Update to registor
                    secondordflag[idx] <= calc_fault;
                    p2[idx] <= p1_val;
                    p1[idx] <= current_val;

                    // Index control
                    if (idx == SIZE - 1) begin
                        state <= IDLE;
                        ready_for_next <= 1'b1;
                    end else begin
                        idx <= idx + 1;
                    end
                end
            endcase
        end
    end
endmodule

/*module second_order_filter_parallel #(
    parameter SIZE = 3,
    parameter DATA_WIDTH = 16,
    parameter logic [DATA_WIDTH-1:0] ACCEL_THRESHOLD = 16'h0080
)(
    input  logic clk, n_rst,
    input  logic signed [DATA_WIDTH-1:0] data_in [SIZE],
    input  logic sample_valid,
    output logic [SIZE-1:0] secondordflag
);
    // Save past 2 frames
    logic signed [DATA_WIDTH-1:0] p1 [SIZE];
    logic signed [DATA_WIDTH-1:0] p2 [SIZE];

    always_ff @(posedge clk or negedge n_rst) begin
        if (!n_rst) begin
            secondordflag <= '0;
            for (int i = 0; i < SIZE; i++) begin
                p1[i] <= '0;
                p2[i] <= '0;
            end
        end else if (sample_valid) begin
            for (int i = 0; i < SIZE; i++) begin

                logic signed [DATA_WIDTH-1:0] current_val, p1_val, p2_val;
                logic signed [DATA_WIDTH-1:0] calc_vel, calc_accel, calc_pred, calc_res;
                
                current_val = data_in[i];
                p1_val      = p1[i];
                p2_val      = p2[i];

                calc_vel   = p1_val - p2_val;
                calc_accel = (current_val - p1_val) - calc_vel;

                // S + V*dt + 0.5*A*dt^2 also used arithmetic shifting >>> to do /2 operation
                calc_pred  = p1_val + calc_vel + (calc_accel >>> 1);
                
                calc_res   = (current_val > calc_pred) ? (current_val - calc_pred) : (calc_pred - current_val);

                secondordflag[i] <= (calc_res > ACCEL_THRESHOLD);
                
                p2[i] <= p1_val;
                p1[i] <= current_val;
            end
        end
    end
endmodule */

// Don't care too much about it. I just tried to make it.
module bounds_check_filter #(
    parameter SIZE = 3,
    parameter DATA_WIDTH = 16,
    parameter signed [DATA_WIDTH-1:0] UPPER_BOUND = 16'h4B00, 
    parameter signed [DATA_WIDTH-1:0] LOWER_BOUND = 16'hE480  
)(
    input  logic clk, n_rst,
    input  logic signed [DATA_WIDTH-1:0] data_in [SIZE],
    input  logic sample_ready,
    output logic [SIZE-1:0] outofboundsflag, // [2:0] vector (size of SIZE)
    output logic ready_for_next
);
    typedef enum logic {IDLE, PROCESS} state_t;
    state_t state;

    logic [$clog2(SIZE):0] idx;
    logic signed [DATA_WIDTH-1:0] latched_data [SIZE];  // SIZE * 16 flip flops will be needed.. If SIZE increases a lot, may be use Block RAM / FIFO

    // Tried to follow same structure with 1st 2nd filter
    logic signed [DATA_WIDTH-1:0] current_val;
    logic calc_fault;

    assign current_val = latched_data[idx];
    
    // Check for magnitude boundaries
    assign calc_fault = (current_val > UPPER_BOUND) || (current_val < LOWER_BOUND);

    always_ff @(posedge clk or negedge n_rst) begin
        if (!n_rst) begin
            state <= IDLE;
            idx <= '0;
            outofboundsflag <= '0;
            ready_for_next <= 1'b1;
            for (int i=0; i<SIZE; i++) latched_data[i] <= '0;
        end else begin
            case (state)
                IDLE: begin
                    if (sample_ready) begin
                        // Input data latch for deterministic 
                        for (int i=0; i<SIZE; i++) latched_data[i] <= data_in[i];
                        outofboundsflag <= '0; // reset flag
                        
                        state <= PROCESS;
                        idx <= '0;
                        ready_for_next <= 1'b0;
                    end
                end
                
                PROCESS: begin
                    // Flag update
                    outofboundsflag[idx] <= calc_fault;

                    if (idx == SIZE - 1) begin
                        state <= IDLE;
                        ready_for_next <= 1'b1;
                    end else begin
                        idx <= idx + 1;
                    end
                end
                
                default: state <= IDLE;
            endcase
        end
    end
endmodule