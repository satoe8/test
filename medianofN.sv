//Author: Aadi Wu wu2091
/*Features: Follows Midval algorithm from An Analysis of Redundancy
Management Algorithms for Asynchronous Fault Tolerant
Control Systems by Gloria Davis: NASA
Scalable to any number of redundant systems, default is 3
ADT7410 uses 16 and 13 bit width(signed), default for module is 16 bits
If a sensor is working, it checks for 20 continuous frames of out-of-bounds readings before raising a flag
If a sensor is failed, it checks for 40 continuous frames of in-bounds behavior before lowering the flag
*/
//SV Module
module medianof3 #(parameter SIZE=3, parameter DATA_WIDTH=16)(
  input logic clk, n_rst,
  input logic [DATA_WIDTH-1:0] datain [SIZE],  
  output logic [DATA_WIDTH-1:0] mdnflag,
  output logic [DATA_WIDTH-1:0] dataout [SIZE],
  output logic [DATA_WIDTH-1:0] medianout,
  output logic maintenance_flag
);
begin
   //15 bits for number + 1 sign bit
  typedef enum {INBOUND, GOTOUT, OUTBOUND, GOTIN, FAIL, NUMSTATES} state_type;
  logic [DATA_WIDTH-1:0] amp [SIZE]; logic [DATA_WIDTH-1:0] d_A [SIZE];
  state_type [SIZE-1:0] STATE, [SIZE-1:0] NEXTSTATE;
  logic [5:0] contig_cnt_in [SIZE];
  logic [5:0] contig_cnt_out [SIZE];
  logic increment_in [SIZE];
  //find amplitudes of each temperature reading and store in amp
  always_comb begin
    int i;
    for (i=0; i < SIZE; i++) begin
      amp[i] = (datain[i] < 0) ? (~datain[i] + 1) : datain[i]; //twos complement
    end
    //compute the average of the pairwise differences between one pipeline and all the others, and check for out-of-bounds
    int j;
    for (i=0; i < SIZE; i++) begin
      d_A[i] = '0;
      for (j=0; j<SIZE; j++) d_A[i] += (amp[i] - amp[j] < 0)? ~(amp[i] - amp[j]) + 1 : amp[i] - amp[j];
      //check for out-of-bound for counter
      if (STATE[i] == INBOUND) begin
        if (d_A[i] > 0.04 * amp[i]) begin increment[i] = 1'b1;
    

      case (STATE[i])
        INBOUND: (d_A[i] > 0.04 * amp[i]) ? GOTOUT : INBOUND;
        GOTOUT: (contig_cnt[i] >= 20) ? OUTBOUND : GOTOUT;
        OUTBOUND: (d_A[i] <= 0.04 * amp[i]) GOTIN : OUTBOUND;
        GOTIN: (contig_cnt[i] >= 40) INBOUND : GOTIN;
        FAIL: 
          default: STATE[i];


      endcase
 
    end
  end //always_comb

  
  always_ff @(posedge clk, negedge n_rst) begin
    if (~n_rst) begin
      STATE = INBOUNDS;
      contig_cnt_in = '0; contig_cnt_out = '0;
    end
    else
      int k;
      for (k=0; k < SIZE; k++) begin
        case (STATE[k])
          INBOUND: begin
            
          end
          GOTOUT: begin
            contig_cnt[k] += increment;
            
          end
          OUTBOUND:
          GOTIN:
          FAIL: 
          default: INBOUND;
        endcase
      end //for
  end

end

endmodule
