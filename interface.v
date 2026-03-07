// aes_tamper_if.sv
interface aes_tamper_if(input logic clk, input logic rst_n);

  // TB -> DUT controls
  logic start;
  logic [127:0] plaintext;
  logic [127:0] key;

  // DUT -> TB outputs
  logic [127:0] ciphertext;
  logic done;
  logic tamper_alert;

  // clocking blocks
  clocking drv_cb @(posedge clk);
    output start, plaintext, key;
  endclocking

  clocking mon_cb @(posedge clk);
    input ciphertext, done, tamper_alert;
  endclocking

  modport DRIVER (clocking drv_cb, input rst_n);
  modport MONITOR (clocking mon_cb, input rst_n);
  modport DUT (input clk, rst_n, start, plaintext, key, output ciphertext, done, tamper_alert);

endinterface