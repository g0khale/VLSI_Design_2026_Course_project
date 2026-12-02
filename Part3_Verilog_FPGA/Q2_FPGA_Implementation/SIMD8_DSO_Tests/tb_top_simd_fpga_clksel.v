`timescale 1ns / 1ps
// Self-checking test of top_simd_fpga_clksel (small dividers: CLK_HZ=1000 -> 1 Hz tick every 1000 clocks is too slow,
// so SLOW_HZ=100 -> tick every 10 clocks; debounce 1 ms = 1 clock)
module tb_top_simd_fpga_clksel;
    reg clk = 0; always #5 clk = ~clk;
    reg [15:0] sw = 0; reg [3:0] btn = 0;
    wire [15:0] led; wire [7:0] ja, jb; wire [3:0] servo;
    top_simd_fpga_clksel #(.CLK_HZ(1000), .SLOW_HZ(100), .FAST_STEP(10), .SLOW_STEP(4), .DEB_MS(1))
        dut (.clk(clk), .btn(btn), .sw(sw), .led(led), .ja(ja), .jb(jb), .servo(servo));
    integer err = 0, i, n = 0, m = 0;
    reg [8:0] e8; reg [4:0] lo, hi;
    reg [9:0] exp_prev = 0;
    // every enabled cycle: SIMD output regs must hold the result of the previous enabled cycle's input regs
    always @(posedge clk) begin
        #1;
        if ($time > 200 && dut.ce_d) begin
            m = m + 1;
            if ({dut.co_simd_r, dut.co_lo_r, dut.s_simd_r} !== exp_prev) begin err = err + 1; $display("ERR enabled-cycle t=%0t", $time); end
        end
        if (dut.ce_d) begin
            lo = dut.a_r[3:0] + dut.b_r[3:0] + dut.cin_r;
            hi = dut.a_r[7:4] + dut.b_r[7:4] + (dut.mode_r ? 1'b0 : lo[4]);
            exp_prev = {hi[4], lo[4], hi[3:0], lo[3:0]};
        end
    end
    task press(input integer k); begin btn[k] = 1; repeat (5) @(posedge clk); btn[k] = 0; repeat (5) @(posedge clk); end endtask
    task chk(input [7:0] A, input [7:0] B, input C, input M); begin
        sw = {B, A}; btn[0] = C; repeat (6) @(posedge clk); #1;
        lo = A[3:0] + B[3:0] + C; e8 = A + B + C; hi = A[7:4] + B[7:4];
        if (!M && led[9:0] !== {e8[8], lo[4], e8[7:0]}) begin err = err + 1; $display("mode0 ERR %h+%h+%b", A, B, C); end
        if ( M && led[9:0] !== {hi[4], lo[4], hi[3:0], lo[3:0]}) begin err = err + 1; $display("mode1 ERR %h+%h+%b", A, B, C); end
        if (servo[0] !== C || servo[1] !== led[9] || servo[2] !== led[7] || servo[3] !== led[8]) begin err = err + 1; $display("servo ERR"); end
        n = n + 1;
    end endtask
    integer t_c, t_o;
    initial begin
        repeat (5) @(posedge clk);
        // MANUAL (always fast, SW13 is only b[5])
        for (i = 0; i < 300; i = i + 1) chk($random, $random, $random, 0);
        chk(8'hFF, 8'h00, 1, 0); chk(8'h00, 8'h20, 0, 0);
        press(1);
        for (i = 0; i < 300; i = i + 1) chk($random, $random, $random, 1);
        press(1); btn[0] = 0;
        // SCOPE mode, fast, worst case, mode 0: C8 must follow cin exactly 2 clocks later, S7 = NOT that
        press(3); sw = 16'h2000; repeat (100) @(posedge clk);
        if (!(led[15] && led[12])) begin err = err + 1; $display("scope/fast LED ERR"); end
        @(posedge servo[0]); t_c = $time; @(posedge servo[1]); t_o = $time;
        $display("scope fast mode0: cin rise -> C8 rise = %0d ns (expect 20)", t_o - t_c);
        if (t_o - t_c != 20) err = err + 1;
        if (servo[2] !== 1'b0) begin err = err + 1; $display("S7 should be 0 when C8=1"); end
        // mode 1: C4 follows cin, C8 stays 0, S7 stays 1
        press(1); repeat (60) @(posedge clk);
        for (i = 0; i < 100; i = i + 1) begin @(posedge clk); #1; if (servo[1] !== 0 || servo[2] !== 1) begin err = err + 1; end end
        @(posedge servo[0]); t_c = $time; @(posedge servo[3]); t_o = $time;
        $display("scope fast mode1: cin rise -> C4 rise = %0d ns (expect 20)", t_o - t_c);
        if (t_o - t_c != 20) err = err + 1;
        press(1);
        // SLOW (SW13 down): registers update only on ticks
        sw = 16'h0000; repeat (400) @(posedge clk);
        if (led[12]) begin err = err + 1; $display("slow LED ERR"); end
        @(posedge servo[0]); t_c = $time; @(posedge servo[1]); t_o = $time;
        $display("scope slow mode0: cin rise -> C8 rise = %0d ns (expect 2 ticks = 200)", t_o - t_c);
        if (t_o - t_c != 200) err = err + 1;
        // sweep, fast
        sw = 16'h6000; repeat (5000) @(posedge clk);
        press(1); repeat (5000) @(posedge clk);
        if (err == 0) $display("RESULT: PASS -- %0d manual vectors, scope timing ok, %0d enabled-cycle checks", n, m);
        else $display("RESULT: FAIL -- %0d errors", err);
        $finish;
    end
endmodule
