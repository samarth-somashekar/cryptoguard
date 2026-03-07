// aes_driver.sv
`include "aes_txn.sv"
class aes_driver;
  virtual aes_tamper_if.DRIVER vif;
  mailbox gen2drv;
  function new(virtual aes_tamper_if.DRIVER vif, mailbox gen2drv);
    this.vif = vif;
    this.gen2drv = gen2drv;
  endfunction

  task run();
    aes_txn t;
    forever begin
      gen2drv.get(t);
      // drive inputs synchronously via clocking block
      @(vif.drv_cb);
      vif.drv_cb.plaintext <= t.plaintext;
      vif.drv_cb.key <= t.key;
      vif.drv_cb.start <= 1'b1;
      @(vif.drv_cb);
      vif.drv_cb.start <= 1'b0;

      // if txn requests tamper, flip plaintext after a short time (simulate tamper)
      if (t.tamper) begin
        // flip input mid-operation to simulate tamper (do on next cycle)
        #15ns; // off-clock small delay to cause mismatch
        @(vif.drv_cb);
        vif.drv_cb.plaintext <= {t.plaintext[126:0], ~t.plaintext[127]}; // simple change
        $display("[%0t] DRIVER: injected tamper change", $time);
      end
      t.display("DRIVER");
    end
  endtask
endclass
