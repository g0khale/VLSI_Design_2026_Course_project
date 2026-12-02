`timescale 1ns / 1ps
module tb_top_cla4_fpga;
    reg clk = 0; always #5 clk = ~clk;
    reg [15:0] sw = 0; wire [15:0] led; wire [7:0] ja, jb;
    top_cla4_fpga #(.CLK_HZ(100), .TEST_HZ(10)) dut (.clk(clk), .sw(sw), .led(led), .ja(ja), .jb(jb));
    integer err = 0, i, nchk = 0;
    reg [4:0] exp_prev = 0;
    always @(posedge clk) begin   // output regs must hold last cycle's a_r+b_r+cin_r
        #1;
        if (sw[15] && $time > 25700) begin
            nchk = nchk + 1;
            if ({dut.cout, dut.sum} !== exp_prev) begin err = err + 1; $display("scope ERR t=%0t", $time); end
        end
        exp_prev = dut.u_dut.a_r + dut.u_dut.b_r + dut.u_dut.cin_r;
    end
    initial begin
        $dumpfile("tb_top_cla4_fpga.vcd"); $dumpvars(0, tb_top_cla4_fpga);
        // manual mode: exhaustive through the switches
        for (i = 0; i < 512; i = i + 1) begin
            sw = {7'b0, i[8:0]}; repeat (5) @(posedge clk); #1;
            if (led[4:0] !== i[3:0] + i[7:4] + i[8]) begin err = err + 1; $display("manual ERR %0d", i); end
        end
        // scope worst-case: led must follow 1111+0000+cin
        sw = 16'h8000; repeat (100) @(posedge clk); #1;
        // scope sweep
        sw = 16'hC000; repeat (2000) @(posedge clk);
        if (err == 0) $display("RESULT: PASS (manual exhaustive 512, %0d scope-mode cycles checked)", nchk); else $display("RESULT: FAIL %0d", err);
        $finish;
    end
endmodule
