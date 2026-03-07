// aes_generator.sv
`include "aes_txn.sv"
class aes_generator;
  mailbox gen2drv;
  function new(mailbox gen2drv);
    this.gen2drv = gen2drv;
  endfunction

  task run(int n = 4);
    aes_txn t;
    for (int i=0;i<n;i++) begin
      t = new();
      assert(t.randomize());
      // occasionally create tamper intent
      t.tamper = ($urandom_range(0,9) == 0); // ~10% tamper
      $display("[%0t] GEN: put txn %0d tamper=%0b pt=%h", $time, i, t.tamper, t.plaintext);
      gen2drv.put(t);
      #30ns;
    end
    $display("[%0t] GEN: finished", $time);
  endtask
endclass
