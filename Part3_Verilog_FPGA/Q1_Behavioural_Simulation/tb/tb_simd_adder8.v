`timescale 1ns / 1ps
module tb_simd_adder8;
    reg  [7:0] a, b;
    reg        cin, simd_mode;
    wire [7:0] sum, sum_base;
    wire       cout_lo, cout, cout_base;
    reg  [8*44:1] note;
    integer i, errors;
    reg  [8:0] exp8;  reg [4:0] exp_lo, exp_hi;

    simd_adder8   dut  (.a(a), .b(b), .cin(cin), .simd_mode(simd_mode), .sum(sum), .cout_lo(cout_lo), .cout(cout));
    cla8_baseline base (.a(a), .b(b), .cin(cin), .sum(sum_base), .cout(cout_base));

    task check; input [8*44:1] txt; reg ok; begin
        note = txt; #10;
        exp8   = a + b + cin;
        exp_lo = a[3:0] + b[3:0] + cin;
        exp_hi = a[7:4] + b[7:4];
        ok = simd_mode ? ({cout_lo, sum[3:0]} === exp_lo && {cout, sum[7:4]} === exp_hi)
                       : ({cout, sum} === exp8);
        if (!ok) begin errors = errors + 1; $display("ERROR %0s", txt); end
        if (simd_mode)
            $display("  [dual 4-bit] %-38s hi: %0d+%0d=%0d  lo: %0d+%0d+%0d=%0d", txt,
                     a[7:4], b[7:4], {cout, sum[7:4]}, a[3:0], b[3:0], cin, {cout_lo, sum[3:0]});
        else
            $display("  [8-bit]      %-38s %0d + %0d + %0d = %0d", txt, a, b, cin, {cout, sum});
        #10;
    end endtask

    initial begin
        $dumpfile("tb_simd_adder8.vcd"); $dumpvars(0, tb_simd_adder8);
        errors = 0;
        $display("Phase 1: directed vectors");
        simd_mode = 0;
        a = 8'h00; b = 8'h00; cin = 0; check("8-bit: 0x00 + 0x00");
        a = 8'h3C; b = 8'h42; cin = 0; check("8-bit: 60 + 66 = 126");
        a = 8'hFF; b = 8'h00; cin = 0; check("8-bit WORST CASE: 0xFF+0x00, cin=0");
        a = 8'hFF; b = 8'h00; cin = 1; check("8-bit WORST CASE: cin 0->1, carry 0..7");
        a = 8'h0F; b = 8'h01; cin = 0; check("8-bit: 15+1, carry crosses CLA0->CLA1");
        a = 8'hFF; b = 8'hFF; cin = 1; check("8-bit: 255+255+1 = 511");
        simd_mode = 1;
        a = 8'h0F; b = 8'h01; cin = 0; check("dual: same 0x0F+0x01, carry BLOCKED");
        a = 8'hFF; b = 8'h00; cin = 1; check("dual: 0xFF+0x00+1, S7 stays 1");
        a = 8'h97; b = 8'h35; cin = 0; check("dual: hi 9+3=12, lo 7+5=12");
        a = 8'hF9; b = 8'h18; cin = 1; check("dual: hi 15+1=16, lo 9+8+1=18");
        a = 8'hFF; b = 8'hFF; cin = 1; check("dual: both lanes overflow");
        simd_mode = 0;
        a = 8'h0F; b = 8'h01; cin = 0; check("back to 8-bit: carry passes again");

        $display("Phase 2: exhaustive 131072 vectors (both modes)");
        note = "exhaustive sweep, both modes";
        for (i = 0; i < 131072; i = i + 1) begin
            {simd_mode, cin, b, a} = i[16:0];
            #1;
            exp8 = a + b + cin; exp_lo = a[3:0] + b[3:0] + cin; exp_hi = a[7:4] + b[7:4];
            if (simd_mode ? !({cout_lo, sum[3:0]} === exp_lo && {cout, sum[7:4]} === exp_hi)
                          : !({cout, sum} === exp8 && {cout_base, sum_base} === exp8)) begin
                errors = errors + 1;
                if (errors < 10) $display("ERROR mode=%0d %0d+%0d+%0d", simd_mode, a, b, cin);
            end
        end
        if (errors == 0) $display("RESULT: PASS -- directed + all 131072 exhaustive checks correct in both modes");
        else             $display("RESULT: FAIL -- %0d errors", errors);
        $finish;
    end
endmodule
