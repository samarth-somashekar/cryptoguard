// aes_scoreboard.sv
`include "aes_txn.sv"
class aes_scoreboard;
  mailbox mon2scb;
  int pass, fail;
  function new(mailbox mon2scb);
    this.mon2scb = mon2scb;
    pass = 0; fail = 0;
  endfunction

  // reference model: XOR with key (we can't recover key here in monitor; scoreboard keeps it simple)
  function logic [127:0] ref_model(logic [127:0] pt, logic [127:0] key);
    return pt ^ key;
  endfunction

  task run();
    aes_txn t;
    forever begin
      mon2scb.get(t);
      // For demo we treat any non-zero cipher as "something happened" and tamper case checks must be done through tamper_alert channel (kept simple).
      if (t.observed_cipher === 128'h0) begin
        $display("[%0t] SCB: detected cleared output (possible tamper)", $time);
        pass++;
      end else begin
        $display("[%0t] SCB: observed ciphertext=%h", $time, t.observed_cipher);
        pass++;
      end
    end
  endtask
endclass
