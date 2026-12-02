`timescale 1ns / 1ps
module tb_cla4;
    reg  [3:0] a, b;
    reg        cin;
    wire [3:0] sum;
    wire       cout;
    reg  [8*40:1] note;
    integer i, errors;

    cla4 dut (.a(a), .b(b), .cin(cin), .sum(sum), .cout(cout));

    reg clk = 0;
    wire [3:0] sum_r; wire cout_r;
    cla4_registered dut_r (.clk(clk), .a(a), .b(b), .cin(cin), .sum(sum_r), .cout(cout_r));

    task check; input [8*40:1] txt; begin
        note = txt; #10;
        if ({cout, sum} !== a + b + cin) begin
            errors = errors + 1;
            $display("ERROR %0s: %0d + %0d + %0d -> got %0d", txt, a, b, cin, {cout, sum});
        end else
            $display("  %-34s a=%b b=%b cin=%b -> cout=%b sum=%b (%0d)", txt, a, b, cin, cout, sum, {cout, sum});
        #10;
    end endtask

    initial begin
        $dumpfile("tb_cla4.vcd"); $dumpvars(0, tb_cla4);
        errors = 0;
        $display("Phase 1: directed vectors");
        a = 4'b0000; b = 4'b0000; cin = 0; check("zero: 0+0+0");
        a = 4'b0101; b = 4'b0011; cin = 0; check("typical: 5+3 = 8");
        a = 4'b1001; b = 4'b0110; cin = 0; check("all propagate, no carry: 9+6 = 15");
        a = 4'b1111; b = 4'b0000; cin = 1; check("WORST CASE: 15+0+1, carry ripples");
        a = 4'b1111; b = 4'b0000; cin = 0; check("worst case back: 15+0+0");
        a = 4'b1111; b = 4'b1111; cin = 1; check("all generate: 15+15+1 = 31");
        a = 4'b1000; b = 4'b1000; cin = 0; check("g3 only: 8+8 = 16 (cout)");
        a = 4'b0111; b = 4'b0001; cin = 0; check("carry c1..c3: 7+1 = 8");

        $display("Phase 2: exhaustive 512 vectors");
        note = "exhaustive sweep (self-checked)";
        for (i = 0; i < 512; i = i + 1) begin
            {cin, b, a} = i[8:0];
            #5;
            if ({cout, sum} !== a + b + cin) begin
                errors = errors + 1;
                $display("ERROR: %0d + %0d + %0d -> %0d", a, b, cin, {cout, sum});
            end
            #5;
        end

        $display("Phase 3: registered CLA, 1-cycle latency");
        note = "registered CLA: Fig 1(i) timing";
        repeat (3) begin
            {cin, b, a} = $random;
            @(posedge clk); #1;
            @(posedge clk); #1;
            if ({cout_r, sum_r} !== dut_r.a_r + dut_r.b_r + dut_r.cin_r || {cout_r, sum_r} !== a + b + cin) begin
                errors = errors + 1; $display("ERROR registered: %0d+%0d+%0d -> %0d", a, b, cin, {cout_r, sum_r});
            end else $display("  registered: %0d + %0d + %0d -> %0d one clock later", a, b, cin, {cout_r, sum_r});
        end
        if (errors == 0) $display("RESULT: PASS -- all directed, all 512 exhaustive and registered checks correct");
        else             $display("RESULT: FAIL -- %0d errors", errors);
        $finish;
    end
    always #10 clk = ~clk;
endmodule
