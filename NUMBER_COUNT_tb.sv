`timescale 1ns/1ps

module NUMBER_COUNT_tb;

  logic clk;
  logic rstn;
  logic [7:0] I_NUM;
  logic sortit;
  logic [7:0] O_NUM;
  logic [7:0] O_CNT;
  logic [7:0] O_MAX_REQUEST_ID;
  logic [7:0] O_MAX_REQUEST_NUM;

  logic [7:0] expected_ram[256];
  integer i;
  integer transaction_count;

  count_numbers dut (
    .clk(clk),
    .rstn(rstn),
    .I_NUM(I_NUM),
    .sortit(sortit),
    .O_NUM(O_NUM),
    .O_CNT(O_CNT),
    .O_MAX_REQUEST_ID(O_MAX_REQUEST_ID),
    .O_MAX_REQUEST_NUM(O_MAX_REQUEST_NUM)
  );

  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  task automatic reset_dut;
    begin
      rstn = 1'b0;
      I_NUM = 8'h00;
      sortit = 1'b0;
      repeat (2) @(posedge clk);
      #1;

      if (O_NUM !== 8'h00)
        $fatal(1, "Reset failed: O_NUM=%0d, expected 0", O_NUM);
      if (O_CNT !== 8'h00)
        $fatal(1, "Reset failed: O_CNT=%0d, expected 0", O_CNT);

      @(negedge clk);
      rstn = 1'b1;
    end
  endtask

  task automatic send_number(input logic [7:0] number,
                             input logic sort);
    logic [7:0] expected_max_id;
    logic [7:0] expected_max_num;
    integer j;
    begin
      @(negedge clk);
      I_NUM = number;
      sortit = sort;

      @(posedge clk);
      #1;

      expected_ram[number] = expected_ram[number] + 8'd1;

      if (O_NUM !== number)
        $fatal(1, "O_NUM mismatch: got %0d, expected %0d", O_NUM, number);
      if (O_CNT !== expected_ram[number])
        $fatal(1, "O_CNT mismatch for %0d: got %0d, expected %0d",
               number, O_CNT, expected_ram[number]);

      if (sort) begin
        expected_max_id = 8'h00;
        expected_max_num = expected_ram[0];
        for (j = 1; j < 256; j = j + 1) begin
          if (expected_ram[j] > expected_max_num) begin
            expected_max_num = expected_ram[j];
            expected_max_id = j[7:0];
          end
        end

        if (O_MAX_REQUEST_ID !== expected_max_id ||
            O_MAX_REQUEST_NUM !== expected_max_num)
          $fatal(1, "Max mismatch: got ID=%0d CNT=%0d, expected ID=%0d CNT=%0d",
                 O_MAX_REQUEST_ID, O_MAX_REQUEST_NUM,
                 expected_max_id, expected_max_num);
      end

      transaction_count = transaction_count + 1;
    end
  endtask

  initial begin
    transaction_count = 0;
    for (i = 0; i < 256; i = i + 1)
      expected_ram[i] = 8'h00;

    reset_dut();

    send_number(8'd65, 1'b0);  // A
    send_number(8'd65, 1'b0);  // A
    send_number(8'd66, 1'b0);  // B
    send_number(8'd66, 1'b1);  // B
    send_number(8'd66, 1'b1);  // B
    send_number(8'd67, 1'b1);  // C

    send_number(8'd65, 1'b1);
    send_number(8'd66, 1'b1);
    send_number(8'd67, 1'b1);

    for (integer k = 0; k < 64; k = k + 1)
      send_number($urandom_range(0, 255), $urandom_range(0, 1));

    $display("PASS: %0d transactions verified", transaction_count);
    $finish;
  end

  initial begin
    #100000;
    $fatal(1, "Timeout: testbench did not complete");
  end

endmodule
