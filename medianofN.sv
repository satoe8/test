//Author: Aadi Wu wu2091
/*Features: Follows Midval algorithm from An Analysis of Redundancy
Management Algorithms for Asynchronous Fault Tolerant
Control Systems by Gloria Davis: NASA
Scalable to any number of redundant systems, default is 3
ADT7410 uses 16 and 13 bit width(signed), default for module is 16 bits
*/
//SV Module
module medianof3 #(parameter SIZE=3, parameter DATA_WIDTH=16)(
  input logic [DATA_WIDTH-1:0] datain [SIZE],  
  output logic [DATA_WIDTH-1:0] mdnflag,
  output logic [DATA_WIDTH-1:0] dataout [SIZE],
  output logic [DATA_WIDTH-1:0] temp,
  output logic maintenance_flag
);
begin
   //15 bits for number + 1 sign bit
  logic [DATA_WIDTH-1:0] amp [SIZE]; logic [DATA_WIDTH-1:0] d_A [SIZE];
  //find amplitudes of each temp reading and store in amp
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
      //check to see if any of them are out of bounds
      if (d_A[i] > 0.04 * amp[i]) mdnflag[i] = '1;
    end
    
    
  end

end
endmodule
