// aes_txn.sv
class aes_txn;
  rand bit [127:0] plaintext;
  rand bit [127:0] key;
  bit tamper; // when set, generator intends to create a tamper situation

  bit [127:0] observed_cipher;
  bit observed_done;
  function void display(string tag="TXN");
    $display("[%0t] %s PT=%h KEY=%h TAMP=%0b => CIPH=%h DONE=%0b", $time, tag, plaintext, key, tamper, observed_cipher, observed_done);
  endfunction
endclass
