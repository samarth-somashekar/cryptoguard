


`timescale 1ns/1ps

module tb_top;

  // ---------------------------------------------------------
  // 1. DUT Signals
  // ---------------------------------------------------------
  logic clk;
  logic rst_n;
  logic start;
  logic tamper_flag;
  logic [127:0] data_in;
  logic [127:0] key_in;
  logic [127:0] ciphertext;
  logic done;

  // ---------------------------------------------------------
  // 2. DUT Instantiation
  // ---------------------------------------------------------
  top_secure_path uut (
    .clk(clk),
    .rst_n(rst_n),
    .start(start),
   // .tamper_flag(tamper_flag),
    .data_in(data_in),
    //.key_in(key_in),
   // .ciphertext(ciphertext),
    .done(done)
  );

  // ---------------------------------------------------------
  // 3. Clock Generation
  // ---------------------------------------------------------
  initial begin
    clk = 0;
    forever #5 clk = ~clk;  // 100MHz clock
  end

  // ---------------------------------------------------------
  // 4. VCD Dump Setup (Guaranteed)
  // ---------------------------------------------------------
  initial begin
    #1;  // ensure time advances before dumping
    $dumpfile("dump.vcd");
    $dumpvars(1,tb_top);  // dump entire testbench hierarchy
    $display("[%0t] VCD dump started successfully.", $time);
  end
  // ---------------------------------------------------------
  // 5. Stimulus Sequence
  // ---------------------------------------------------------
  initial begin
    // Initialize inputs
    rst_n = 0;
    start = 0;
    tamper_flag = 0;
    data_in = 128'hDEADBEEFCAFEBABE_DEADBEEFCAFEBABE;
    key_in  = 128'hA5A5A5A5A5A5A5A5_A5A5A5A5A5A5A5A5;

    // Apply reset
    #20;
    rst_n = 1;
    $display("[%0t] Reset deasserted", $time);

    // Start encryption
    #10;
    start = 1;
    #10;
    start = 0;
    $display("[%0t] Encryption started", $time);

    // Simulate normal operation
    #100;
    $display("[%0t] Ciphertext = %h", $time, ciphertext);

    // Inject tamper signal
    tamper_flag = 1;
    $display("[%0t] Tamper event triggered!", $time);
    #50;
    tamper_flag = 0;

    // Wait and finish
    #100;
    $display("[%0t] Simulation completed.", $time);
    $finish;
  end

endmodule
