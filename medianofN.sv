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
  output logic [DATA_WIDTH-1:0] finaltemp,
  output logic maintenance_flag
);
begin
   //15 bits for number + 1 sign bit
  typedef enum {INBOUND, GOTOUT, OUTBOUND, GOTIN, FAIL, NUMSTATES} state_type;
  logic [DATA_WIDTH-1:0] amp [SIZE]; logic [DATA_WIDTH-1:0] d_A [SIZE];
  state_type [SIZE-1:0] STATE, [SIZE-1:0] NEXTSTATE;
  logic [5:0] contig_cnt [SIZE];
  logic mdnflag_local[SIZE];
  logic [SIZE-1:0] finaltemp_local;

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
      
      //NEXT_STATE_LOGIC 
      case (STATE[i])
        INBOUND: begin
          contig_cnt[i] = 0; increment[i] = 0; NEXTSTATE[i] = INBOUND;  mdnflag_local[i] = 0;
          if (d_A[i] > 0.04 * amp[i]) begin
            NEXTSTATE[i] = GOTOUT; end
        end
        GOTOUT: begin
          NEXTSTATE[i] = GOTOUT;
          if (contig_cnt[i] >= 20)) begin
            NEXTSTATE[i] = OUTBOUND;
          else if (d_A[i] <= 0.04 * amp[i]) begin
            NEXTSTATE[i] = INBOUND;
          end
        end
        OUTBOUND: begin
          NEXTSTATE[i] = OUTBOUND;
          if (d_A[i] <= 0.04 * amp[i]) begin
            NEXTSTATE[i] = GOTOUT;end
        end
        GOTIN: begin
          NEXTSTATE[i] = GOTIN;
          if (contig_cnt[i] >= 40) begin
            NEXTSTATE[i] = INBOUND; 
          end
          else if (d_A[i] > 0.04 * amp[i]) begin
            NEXTSTATE[i] = OUTBOUND;
          end
        end
        FAIL: //if there are < 2 working sensors
        default: NEXTSTATE[i] = INBOUND;
      endcase

    
 
    end //for
    //voting + median choosing
        if (SIZE==3)
          assign finaltemp_local = #(.W(DATA_WIDTH) median3 (data
    //TODO: write a quickselect function that finds the median of all the datain whose state is INBOUND or GOTOUT.

        
  end //always_comb (E)
  
  always_comb begin
    int good_count = 0;
    logic signed [DATA_WIDTH-1:0] valid_samples [SIZE];

    // Fill valid_samples with senors that aren't failing
    for (int k = 0; k < SIZE; k++) begin
      if (STATE[k] == INBOUND || STATE[k] == GOTOUT) begin
        valid_samples[good_count] = datain[k];
	good count++;
      end
    end

    // FLAG FOR MAINTENANCE: when we can no longer perform detection
    case (good_count)
      3: finaltemp_local = median3(valid_samples[0], valid_samples[1], valid_samples[2]);
      2: finaltemp_local = (valid_samples[0] + valid_samples[1]) >>> 1; // Avg of 2
      1: finaltemp_local = valid_samples[0]
      default: finaltemp_local = '0;
    endcase
  end
// (E)

  always_ff @(posedge clk, negedge n_rst) begin: OUTPUTS
    if (~n_rst) begin
      STATE = INBOUNDS;
      contig_cnt = '0;
    end
    else
      dataout <= datain;
      STATE <= NEXTSTATE;
      mdnflag <= mdnflag_local;
      finaltemp = finaltemp_local;
    int k;
    for (k=0; k<SIZE; k++) begin
      case (STATE[k]) begin
        INBOUND: begin contig_cnt[k] = 0; mdnflag_local[k] = 0; end
        GOTOUT: begin contig_cnt[k] += 1; mdnflag_local[k] = 0; end
        OUTBOUND: begin contig_cnt[k] = 0; mdnflag_local[k] = 1; end
        GOTIN: begin contig_cnt[k] += 1; mdnflag_local[k] = 1; end
        FAIL: //figure out
        default: begin contig_cnt[k] = 0; mdnflag_local[k] = 0; end
      endcase
  end

end

endmodule

function automatic logic signed [W-1:0] median3 #(int W=16)
(
  input logic signed [W-1:0] a,
  input logic signed [W-1:0] b,
  input logic signed [W-1:0] c
);
  if (a < b) begin
    if (b < c)      return b; // a<b<c
    else if (a < c) return c; // a<c<=b
    else            return a; // c<=a<b
  end else begin // a>=b
    if (a < c)      return a; // b<=a<c
    else if (b < c) return c; // b<c<=a
    else            return b; // c<=b<=a
  end
endfunction
