//==============================================================
// Secure Key Manager with FSM and Tamper Detection
//==============================================================
module key_manager #(
  parameter KEY_WIDTH = 128,
  parameter NUM_KEYS  = 4
)(
  input  logic                  clk,
  input  logic                  rst_n,
  input  logic [1:0]            cmd,            // 00:IDLE, 01:LOAD, 10:VERIFY, 11:TRANSFER
  input  logic [$clog2(NUM_KEYS)-1:0] key_idx,  // key slot index
  input  logic [KEY_WIDTH-1:0]  key_in,
  input  logic                  auth_valid,
  input  logic                  tamper_detect,  // NEW tamper input
  output logic [KEY_WIDTH-1:0]  key_out,
  output logic                  key_valid,
  output logic                  busy,
  output logic                  error_flag,
  output logic [NUM_KEYS-1:0]   key_slot_valid
);

  // FSM state encoding
  typedef enum logic [2:0] {
    IDLE         = 3'b000,
    LOAD_KEY     = 3'b001,
    VERIFY_KEY   = 3'b010,
    TRANSFER_KEY = 3'b011,
    ERROR        = 3'b100
  } state_t;

  state_t state, next_state;

  // Internal registers
  logic [KEY_WIDTH-1:0] key_reg;
  logic valid_flag;

  // Sequential logic
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state          <= IDLE;
      key_out        <= '0;
      key_reg        <= '0;
      key_slot_valid <= '0;
      key_valid      <= 1'b0;
      error_flag     <= 1'b0;
      busy           <= 1'b0;
      valid_flag     <= 1'b0;
    end
    else if (tamper_detect) begin
      // Immediate zeroization
      state       <= ERROR;
      key_out     <= '0;
      key_reg     <= '0;
      key_valid   <= 1'b0;
      error_flag  <= 1'b1;
      busy        <= 1'b0;
    end
    else begin
      state <= next_state;

      case (state)
        IDLE: begin
          busy       <= 1'b0;
          key_valid  <= 1'b0;
          error_flag <= 1'b0;
          if (cmd == 2'b01) begin // LOAD_KEY
            key_reg               <= key_in;
            key_slot_valid[key_idx] <= 1'b1;
          end
        end

        LOAD_KEY: begin
          busy <= 1'b1;
        end

        VERIFY_KEY: begin
          busy <= 1'b1;
          if (auth_valid) begin
            valid_flag <= 1'b1;
            key_valid  <= 1'b1;
          end
        end

        TRANSFER_KEY: begin
          busy <= 1'b1;
          key_out  <= key_reg;   // Direct transfer after verify
          key_valid <= 1'b1;
        end


        ERROR: begin
          key_out    <= '0;
          key_valid  <= 1'b0;
          busy       <= 1'b0;
          error_flag <= 1'b1;
        end
      endcase
    end
  end

  // Next-state logic
  always_comb begin
    next_state = state;
    case (state)
      IDLE:         if (cmd == 2'b01) next_state = LOAD_KEY;
      LOAD_KEY:     if (cmd == 2'b10) next_state = VERIFY_KEY;
      VERIFY_KEY:   if (cmd == 2'b11) next_state = TRANSFER_KEY;
      TRANSFER_KEY: if (tamper_detect) next_state = ERROR;
      ERROR:        next_state = ERROR;
    endcase
  end

endmodule