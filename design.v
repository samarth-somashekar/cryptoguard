`timescale 1ns/1ps

//---------------------------------------
// key_manager.sv
//---------------------------------------
module key_manager (
  input  logic        clk,
  input  logic        rst,
  input  logic        start,
  output logic [127:0] key_out,
  output logic         valid_key,
  output logic         done
);

  typedef enum logic [1:0] { KM_IDLE=2'b00, KM_LOAD=2'b01, KM_DONE=2'b10 } km_state_t;
  km_state_t state;

  // simple fixed key for demo; in real design this will be generated/loaded
  localparam logic [127:0] FIXED_KEY = 128'h0F1E2D3C4B5A69788796A5B4C3D2E1F0;

  always_ff @(posedge clk or negedge rst) begin
    if (!rst) begin
      state <= KM_IDLE;
      valid_key <= 1'b0;
      done <= 1'b0;
      key_out <= '0;
    end else begin
      case (state)
        KM_IDLE: begin
          valid_key <= 1'b0;
          done <= 1'b0;
          if (start) state <= KM_LOAD;
        end
        KM_LOAD: begin
          key_out <= FIXED_KEY;
          valid_key <= 1'b1;
          done <= 1'b1;
          state <= KM_DONE;
        end
        KM_DONE: begin
          valid_key <= 1'b1;
          done <= 1'b1;
          if (!start) state <= KM_IDLE;
        end
      endcase
    end
  end

endmodule


//---------------------------------------
// encrypt_core.sv
//---------------------------------------
module encrypt_core #(
  parameter int DATA_WIDTH = 128,
  parameter int KEY_WIDTH  = 128,
  parameter int NUM_ROUNDS = 4
)(
  input  logic                    clk,
  input  logic                    rst_n,
  input  logic                    start,
  input  logic [DATA_WIDTH-1:0]   data_in,
  input  logic [KEY_WIDTH-1:0]    key_in,
  output logic                    busy,
  output logic                    done,
  output logic [DATA_WIDTH-1:0]   data_out,
  output logic [3:0]              round_cnt
);

  typedef enum logic [1:0] { S_IDLE=2'b00, S_PROC=2'b01, S_DONE=2'b10 } state_t;
  state_t state;

  logic [DATA_WIDTH-1:0] state_reg;
  logic [DATA_WIDTH-1:0] out_reg;

  assign data_out = out_reg;
  assign busy = (state == S_PROC);

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= S_IDLE;
      state_reg <= '0;
      out_reg <= '0;
      done <= 1'b0;
      round_cnt <= '0;
    end else begin
      done <= 1'b0;
      case (state)
        S_IDLE: begin
          if (start) begin
            state_reg <= data_in;
            round_cnt <= 0;
            state <= S_PROC;
          end
        end
        S_PROC: begin
          // simple "round": rotate key and XOR
          int shift_bits;
          logic [DATA_WIDTH-1:0] krot;
          shift_bits = (round_cnt * 8) % DATA_WIDTH;
          krot = (key_in << shift_bits) | (key_in >> (DATA_WIDTH - shift_bits));

          state_reg <= state_reg ^ krot;
          round_cnt <= round_cnt + 1;

          if (round_cnt == (NUM_ROUNDS - 1)) begin
            state <= S_DONE;
          end
        end
        S_DONE: begin
          out_reg <= state_reg;
          done <= 1'b1;
          state <= S_IDLE;
        end
      endcase
    end
  end

endmodule


//---------------------------------------
// tamper_detect3.sv
//---------------------------------------
module tamper_detect3 #(
  parameter DATA_WIDTH = 128,
  parameter KEY_WIDTH  = 128
)(
  input  logic                   clk,
  input  logic                   rst_n,
  input  logic                   start,
  input  logic [DATA_WIDTH-1:0]  data_in,
  input  logic [KEY_WIDTH-1:0]   key_in,
  input  logic [3:0]             round_cnt,
  input  logic                   aes_busy,
  output logic                   tamper_detected
);

  typedef enum logic [1:0] { T_IDLE=2'b00, T_MON=2'b01, T_ALERT=2'b10 } tstate_t;
  tstate_t tstate;

  logic [DATA_WIDTH-1:0] last_data;
  logic [KEY_WIDTH-1:0]  last_key;
  logic [3:0] last_round;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      tstate <= T_IDLE;
      tamper_detected <= 1'b0;
      last_data <= '0;
      last_key  <= '0;
      last_round <= '0;
    end else begin
      case (tstate)
        T_IDLE: begin
          tamper_detected <= 1'b0;
          if (start) begin
            tstate <= T_MON;
            last_data <= data_in;
            last_key <= key_in;
            last_round <= round_cnt;
          end
        end
        T_MON: begin
          if ((start && !aes_busy) ||
              (aes_busy && (data_in != last_data)) ||
              (aes_busy && (key_in != last_key)) ||
              (round_cnt < last_round && aes_busy)) begin
            tstate <= T_ALERT;
          end
          last_data <= data_in;
          last_key <= key_in;
          last_round <= round_cnt;
        end
        T_ALERT: begin
          tamper_detected <= 1'b1;
        end
        default: tstate <= T_IDLE;
      endcase
    end
  end

endmodule


//---------------------------------------
// top_secure_path.sv
//---------------------------------------
module top_secure_path (
  input  logic         clk,
  input  logic         rst_n,
  input  logic         start,
  input  logic [127:0] data_in,
  output logic [127:0] data_out,
  output logic         done,
  output logic         tamper_detected
);

  logic [127:0] key_out;
  logic         valid_key;
  logic         km_done;

  logic         aes_busy;
  logic [3:0]   round_cnt;
  logic         aes_done;

  key_manager km_inst (
    .clk(clk),
    .rst(rst_n),
    .start(start),
    .key_out(key_out),
    .valid_key(valid_key),
    .done(km_done)
  );

  encrypt_core aes_inst (
    .clk(clk),
    .rst_n(rst_n),
    .start(start),
    .data_in(data_in),
    .key_in(key_out),
    .busy(aes_busy),
    .done(aes_done),
    .data_out(data_out),
    .round_cnt(round_cnt)
  );

  tamper_detect3 td_inst (
    .clk(clk),
    .rst_n(rst_n),
    .start(start),
    .data_in(data_in),
    .key_in(key_out),
    .round_cnt(round_cnt),
    .aes_busy(aes_busy),
    .tamper_detected(tamper_detected)
  );

  assign done = aes_done & valid_key;

endmodule
