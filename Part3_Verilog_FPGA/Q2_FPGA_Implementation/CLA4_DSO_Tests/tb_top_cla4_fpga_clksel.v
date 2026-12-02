`timescale 1ns / 1ps
// Self-checking test of top_cla4_fpga_clksel with small dividers (CLK_HZ=100, SLOW_HZ=10 -> tick every 10 clocks)
module tb_top_cla4_fpga_clksel;
    reg clk = 0; always #5 clk = ~clk;
    reg [15:0] sw = 0; wire [15:0] led; wire [7:0] ja, jb; wire [3:0] servo;
    top_cla4_fpga_clksel #(.CLK_HZ(100), .SLOW_HZ(10), .FAST_STEP(10), .SLOW_STEP(4)) dut (.clk(clk), .sw(sw), .led(led), .ja(ja), .jb(jb), .servo(servo));
    integer err = 0, i, n = 0, t0, t1, t2;
    reg [4:0] exp_prev = 0;
    // whenever registers are enabled, outputs must equal the previous enabled-cycle's a_r+b_r+cin_r
    always @(posedge clk) begin
        #1;
        if ($time > 200 && dut.ce_d) begin
            n = n + 1;
            if ({dut.cout, dut.sum} !== exp_prev) begin err = err + 1; $display("ERR t=%0t", $time); end
        end
        if (dut.ce_d) exp_prev = dut.a_r + dut.b_r + dut.cin_r;
    end
    initial begin
        // fast mode, manual: exhaustive through switches
        sw[13] = 1;
        for (i = 0; i < 512; i = i + 1) begin
            sw[8:0] = i[8:0]; repeat (6) @(posedge clk); #1;
            if (led[4:0] !== i[3:0] + i[7:4] + i[8]) begin err = err + 1; $display("fast manual ERR %0d", i); end
        end
        // slow mode, manual: output must NOT appear after 6 clocks, only after 2 ticks
        sw = 16'h0000; repeat (40) @(posedge clk);
        sw[3:0] = 4'hF; sw[8] = 1;               // 15+0+1 = 16 -> cout
        repeat (4) @(posedge clk); #1;
        if (led[4] !== 1'b0) begin err = err + 1; $display("slow mode updated too early"); end
        repeat (30) @(posedge clk); #1;
        if (led[4:0] !== 5'b10000) begin err = err + 1; $display("slow mode result wrong %b", led[4:0]); end
        // scope modes, fast and slow
        sw = 16'hA000; repeat (400) @(posedge clk);        // scope + fast
        sw = 16'h8000; repeat (400) @(posedge clk);        // scope + slow
        sw = 16'hE000; repeat (3000) @(posedge clk);       // scope + sweep + fast
        if (err == 0) $display("RESULT: PASS (fast 512 manual, slow timing, %0d enabled-cycle checks)", n);
        else $display("RESULT: FAIL %0d", err);
        $finish;
    end
endmodule
