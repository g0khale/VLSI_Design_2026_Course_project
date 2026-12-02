`timescale 1ns / 1ps
// self-checking test of top_simd_fpga (small clock divider values for speed)
module tb_top_simd_fpga;
    reg clk = 0; always #5 clk = ~clk;
    reg [15:0] sw = 0; reg [3:0] btn = 0;
    wire [15:0] led; wire [7:0] ja, jb;
    top_simd_fpga #(.CLK_HZ(1000), .TEST_HZ(100), .DEB_MS(1)) dut (.clk(clk), .btn(btn), .sw(sw), .led(led), .ja(ja), .jb(jb));
    integer err = 0, i, n = 0;
    reg [8:0] e8; reg [4:0] lo, hi;
    task press(input integer k); begin btn[k] = 1; repeat (5) @(posedge clk); btn[k] = 0; repeat (5) @(posedge clk); end endtask
    task chk(input [7:0] A, input [7:0] B, input C, input M); begin
        sw = {B, A}; btn[0] = C; repeat (6) @(posedge clk); #1;
        lo = A[3:0] + B[3:0] + C; e8 = A + B + C; hi = A[7:4] + B[7:4];
        if (!M && led[9:0] !== {e8[8], lo[4], e8[7:0]}) begin err = err + 1; $display("mode0 ERR %h+%h+%b led=%b", A, B, C, led[9:0]); end
        if ( M && led[9:0] !== {hi[4], lo[4], hi[3:0], lo[3:0]}) begin err = err + 1; $display("mode1 ERR %h+%h+%b led=%b", A, B, C, led[9:0]); end
        n = n + 1;
    end endtask
    initial begin
        $dumpfile("tb_top_simd_fpga.vcd"); $dumpvars(0, tb_top_simd_fpga);
        repeat (5) @(posedge clk);
        for (i = 0; i < 300; i = i + 1) chk($random, $random, $random, 0);
        chk(8'hFF, 8'h00, 1, 0); chk(8'h0F, 8'h01, 0, 0);
        press(1);                                   // SIMD_MODE = 1
        for (i = 0; i < 300; i = i + 1) chk($random, $random, $random, 1);
        chk(8'hFF, 8'h00, 1, 1); chk(8'h0F, 8'h01, 0, 1);
        press(2);                                   // show baseline (always 8-bit)
        for (i = 0; i < 100; i = i + 1) chk($random, $random, $random, 0);
        if (err == 0) $display("RESULT: PASS -- %0d vectors (mode 0, mode 1, baseline) correct", n);
        else $display("RESULT: FAIL -- %0d errors", err);
        $finish;
    end
endmodule
