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
      typedef enum {S0, S1, S2, S3} type_channel_health;
      typedef enum {HEALTHY, NOTVOTE, PASSTHRU, FAILURE} type_sys_health;
      integer idx;
      
      type_channel_health CHNL_HEALTH [SIZE];
      type_sys_health SYS_HEALTH;
      logic VALID [SIZE];
      logic [SIZE-1:0] numvalid;
      
      always_comb begin: DETERMINE_HEALTH
            //individual channel heatlth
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
      end //always_comb: DETERMINE_HEALTH

      always_comb begin: OUTPUT

      end
endmodule //always_comb: OUTPUT

//add median function
