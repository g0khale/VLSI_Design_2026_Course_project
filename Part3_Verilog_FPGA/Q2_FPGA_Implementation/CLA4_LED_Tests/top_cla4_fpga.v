// ============================================================================
// top_cla4_fpga.v -- Boolean board wrapper for Part I (registered 4-bit CLA)
// Aditya Mandar Gokhale, 2025102108
//
// The adder itself is cla4_registered (cla4.v + cla4_registered.v, unchanged),
// clocked by the 100 MHz board clock.
//
// MANUAL mode (SW15 = 0):  a = SW3..SW0, b = SW7..SW4, cin = SW8
//      LD3..LD0 = sum, LD4 = cout   (registered: updates on the clock)
//      LD12..LD5 off, LD15 = 0 (manual mode)
//
// SCOPE mode (SW15 = 1): a built-in pattern generator drives the adder,
//                        one new input vector every 1 us (TEST_HZ)
//      SW14 = 0 : WORST-CASE test  A = 1111, B = 0000, cin = 500 kHz square wave
//                 -> cout and every sum bit toggle (S = 1111 <-> 0000, C4 = 0 <-> 1)
//      SW14 = 1 : SWEEP test {cin, b, a} counts through all 512 combinations,
//                 one per 1 us (full sweep = 512 us); trigger pulse at the start
//      LD15 = 1 (scope mode), LD14 = SW14, LD3..LD0 / LD4 still show sum / cout
//
// Oscilloscope header signals (each signal drives BOTH pins of a P/N pair):
//   JA pair 1 = cin (stimulus)       JA pair 2 = cout (C4)
//   JA pair 3 = sum[3]               JA pair 4 = trigger (1-clock pulse)
//   JB pair 1 = sum[0]  JB pair 2 = sum[1]  JB pair 3 = sum[2]  JB pair 4 = a[0]
// ============================================================================
`timescale 1ns / 1ps
module top_cla4_fpga #(
    parameter integer CLK_HZ  = 100_000_000,
    parameter integer TEST_HZ = 1_000_000
)(
    input  wire        clk,
    input  wire [15:0] sw,
    output wire [15:0] led,
    output wire [7:0]  ja,      // ja[2k], ja[2k+1] = P/N pins of pair k+1
    output wire [7:0]  jb
);
    // ---- synchronise the switches to the clock
    reg [15:0] sw_s0 = 0, sw_s = 0;
    always @(posedge clk) begin sw_s0 <= sw; sw_s <= sw_s0; end
    wire scope = sw_s[15];
    wire sweep_mode = sw_s[14];

    // ---- pattern generator: one step every CLK_HZ/TEST_HZ clocks
    localparam integer STEP = CLK_HZ / TEST_HZ;
    reg [31:0] cnt = 0;
    reg [8:0]  vec = 0;          // {cin, b, a} in sweep mode
    reg        tgl = 0, trig = 0;
    always @(posedge clk) begin
        trig <= 1'b0;
        if (cnt >= STEP - 1) begin
            cnt  <= 0;
            tgl  <= ~tgl;
            vec  <= vec + 1'b1;
            trig <= sweep_mode ? (vec == 9'h1FF) : ~tgl;   // sweep start / cin rising
        end else cnt <= cnt + 1;
    end

    // ---- stimulus selection
    wire [3:0] a   = scope ? (sweep_mode ? vec[3:0] : 4'b1111) : sw_s[3:0];
    wire [3:0] b   = scope ? (sweep_mode ? vec[7:4] : 4'b0000) : sw_s[7:4];
    wire       cin = scope ? (sweep_mode ? vec[8]   : tgl)     : sw_s[8];

    // ---- the Part I circuit (Fig. 1(i))
    wire [3:0] sum;
    wire       cout;
    cla4_registered u_dut (.clk(clk), .a(a), .b(b), .cin(cin), .sum(sum), .cout(cout));

    // ---- outputs
    assign led = {scope, sweep_mode & scope, 9'b0, cout, sum};
    assign ja  = {{2{trig}}, {2{sum[3]}}, {2{cout}}, {2{cin}}};
    assign jb  = {{2{a[0]}}, {2{sum[2]}}, {2{sum[1]}}, {2{sum[0]}}};
endmodule
