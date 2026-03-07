// aes_monitor.sv
`include "aes_txn.sv"
class aes_monitor;
  virtual aes_tamper_if.MONITOR vif;
  mailbox mon2scb;

  function new(virtual aes_tamper_if.MONITOR vif, mailbox mon2scb);
    this.vif = vif;
    this.mon2scb = mon2scb;
  endfunction

  task run();
    aes_txn t;
    forever begin
      @(vif.mon_cb);
      if (vif.mon_cb.done) begin
        t = new();
        t.observed_cipher = vif.mon_cb.ciphertext;
        t.observed_done = vif.mon_cb.done;
        $display("[%0t] MON: observed cipher=%h done=%b tamper_alert=%b", $time, vif.mon_cb.ciphertext, vif.mon_cb.done, vif.mon_cb.tamper_alert);
        mon2scb.put(t);
      end
    end
  endtask
endclass
