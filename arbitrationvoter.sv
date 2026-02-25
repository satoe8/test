//Author: Aadi Wu wu2091
/*
Uses comb logic to determine individual input channel health using fault flags outputted by valuecheck, firstorder, and secondorder filtering modules.

-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
Truth Table for Individual Channels:

outofboundsflag[i] | firstordflag[i] | secordflag[i] | valid[i] | channelhealth[i]
----------------------------------------------------------------------------------
      1            |       x         |      x        |   0       |        S3      |
----------------------------------------------------------------------------------
      0            |       1         |      x        |   0       |        S2      |
----------------------------------------------------------------------------------
      0            |       0         |      1        |   1       |        S1      |
----------------------------------------------------------------------------------
      0            |       0         |      0        |   1       |        S0      |
-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
Uses comb logic to determine system health
Truth Table for System Health:Truth Table for Individual Channels:

#valid channels    | system health   | Notes
----------------------------------------------------------------------------------
      4            |   HEALTHY       |  Output median value
----------------------------------------------------------------------------------
      3            |   HEALTHY       |  Output median value
----------------------------------------------------------------------------------
      2            |   NOTVOTE       |  Output larger value
----------------------------------------------------------------------------------
      1            |   PASSTHRU      |  Pass-through
----------------------------------------------------------------------------------
      0            |   FAILURE       |  Raise maintenence flag, output failure constant


Performs voting on all valid voices
*/

module arbitrationvoter #(parameter SIZE=4, parameter DATA_WIDTH=16) (
      input logic [SIZE-1:0] outofboundsflag, firstordflag, secordflag,
      input logic [DATA_WIDTH-1:0] data_in [SIZE],
      output logic [DATA_WIDTH-1:0] data_out [SIZE],
      output logic [1:0] channel_health [SIZE],
      output logic [1:0] system_health,
      output logic [DATA_WIDTH-1:0] finaltemp
      );
      
      localparam FAILURE_TEMP = -(1 <<< (DATA_WIDTH-1)); //minimum signed value, used as output in failure case
      typedef enum logic [1:0] {S0, S1, S2, S3} type_channel_health;
      typedef enum logic [1:0] {HEALTHY, NOTVOTE, PASSTHRU, FAILURE} type_sys_health;
      integer idx, kdx;
      
      type_channel_health CHNL_HEALTH [SIZE];
      type_sys_health SYS_HEALTH;
      logic VALID [SIZE];
      logic [SIZE-1:0] numvalid;
      
      //pass raw values thru
      assign data_out = data_in;
//FX LIST
//-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
      function automatic integer find_passthru_idx (
            input logic VALID [SIZE] 
      );
            integer i;
            for (i=0; i < SIZE; i++) begin
                  if(VALID[i] == 1)  return i;
            end
            return 0;
      endfunction

      function automatic logic [DATA_WIDTH-1:0] findmedian( //only supports until numvalid == 4
            input logic VALID[SIZE], input logic [DATA_WIDTH-1:0] data_in [SIZE], input logic [1:0] numvalid [SIZE]
      );
            logic [DATA_WIDTH-1:0] median;
            if (numvalid > 4) begin
                  //use sangjin bubble sort
            end
            else if (numvalid == 4) begin
                  //fill in
            end
            else if (numvalid == 3) begin
                  //fill in
            end
            else if (numvalid == 2) begin
                  //choose max
            end
            else begin

            end
            end
          return expression;
      endfunction
//-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=      
      always_comb begin
            //DETERMINE HEALTH
            //indv channel health
            for (idx=0; idx < SIZE; idx++) begin
                  if (outofboundsflag[idx]) begin CHNL_HEALTH[idx] = S3; VALID[idx] = 0; end
                  else begin
                        if (firstordflag[idx]) begin CHNL_HEALTH[idx] = S2; VALID[idx] = 0; end
                        else if (secordflag[idx]) begin CHNL_HEALTH[idx] = S1; VALID[idx] = 1; end
                        else begin CHNL_HEALTH[idx] = S0; VALID[idx] = 1; end
                  end
            end // for loop channel health
            //system health
            numvalid = $countones(VALID);
            if (numvalid > 2) SYS_HEALTH = HEALTHY;
            else if (numvalid == 2) SYS_HEALTH = NOTVOTE;
            else if (numvalid == 1) SYS_HEALTH = PASSTHRU;
            else SYS_HEALTH = FAILURE;
            
            //OUTPUT
            //connect local vars w output ports
            for (kdx=0; kdx<SIZE; kdx++) channel_health[kdx] = CHNL_HEALTH[kdx];
            system_health = SYS_HEALTH;
            //output final temperature value
            case (SYS_HEALTH) begin
                  HEALTHY: finaltemp = findmedian(VALID, data_in, numvalid);
                  NOTVOTE: finaltemp = findmedian(VALID, data_in, numvalid);
                  PASSTHRU: finaltemp = data_in [find_passthru_idx(VALID)];
                  FAILURE: finaltemp = FAILURE_TEMP;
            endcase
      end//always_comb
                  
endmodule 


