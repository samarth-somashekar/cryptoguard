// aes_env.sv
`include "aes_driver.sv"
`include "aes_monitor.sv"
`include "aes_scoreboard.sv"
`include "aes_generator.sv"

class aes_env;
  // components
  aes_driver drv;
  aes_monitor mon;
  aes_scoreboard scb;
  aes_generator gen;

  // mailboxes
  mailbox gen2drv;
  mailbox mon2scb;

  virtual aes_tamper_if vif;

  function new(virtual aes_tamper_if vif);
    this.vif = vif;
    gen2drv = new();
    mon2scb = new();
    drv = new(vif.DRIVER, gen2drv);
    mon = new(vif.MONITOR, mon2scb);
    scb = new(mon2scb);
    gen = new(gen2drv);
  endfunction

  task run();
    fork
      drv.run();
      mon.run();
      scb.run();
      gen.run(6); // generate 6 transactions
    join_none
  endtask
endclass
