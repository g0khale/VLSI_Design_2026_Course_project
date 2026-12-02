// ============================================================================
// top_cla4_fpga_clksel.v -- Boolean board wrapper for Part I with a CLOCK-SPEED switch
// Aditya Mandar Gokhale, 2025102108
//
// The registered 4-bit CLA (Fig. 1(i)): 9 input registers -> cla4 -> 5 output registers.
//
// SW13 = REGISTER CLOCK SPEED
//   SW13 down : SLOW. The registers update only once per second (1 Hz), so you can
//               watch launch and capture on the LEDs: change an input, 1 s later the
//               input register takes it (LD6), 1 s after that the output register (LD4).
//   SW13 up   : FAST. The registers update on every edge of the 100 MHz board clock
//               (normal operation; use this for the oscilloscope tests).
//   How it works (good for the viva): the 100 MHz oscillator itself can never be
//   switched off or changed, so the slow mode uses a CLOCK ENABLE: all registers
//   still sit on the 100 MHz clock, but in slow mode they only load a new value on
//   the one clock cycle per second when 'tick' = 1. This is the standard, safe way to
//   slow logic down on an FPGA (dividing the clock with logic would create a
//   second, skewed clock).
//
// MANUAL mode (SW15 down): a = SW3..SW0, b = SW7..SW4, cin = SW8
// SCOPE  mode (SW15 up)  : built-in pattern generator (A = 1111, B = 0000, cin toggling
//                          if SW14 down; sweep of all 512 inputs if SW14 up).
//   fast clock: one new vector every 1 us  (cin = 500 kHz square wave)
//   slow clock: one new vector every 4 s   (cin changes every 4 s; watch the LEDs)
//
// LEDs: LD3..LD0 = sum, LD4 = cout (output registers = CAPTURE)
//       LD5 = cin going into the input register, LD6 = cin_r (input register = LAUNCH)
//       LD12 = blinks on every register update in slow mode (on steadily in fast mode)
//       LD13 = clock mode (on = fast 100 MHz), LD14 = sweep test, LD15 = scope mode
// Scope pins: same as before. JA pair1 = cin, pair2 = cout, pair3 = sum[3], pair4 = trigger
//             SERVO headers (signal pin): SERVO0 = cin, SERVO1 = cout, SERVO2 = sum[3], SERVO3 = trigger
//             JB pair1..3 = sum[0..2], pair4 = a[0]
// ============================================================================
`timescale 1ns / 1ps
module top_cla4_fpga_clksel #(
    parameter integer CLK_HZ   = 100_000_000,
    parameter integer SLOW_HZ  = 1,           // register update rate in slow mode
    parameter integer FAST_STEP = 100,        // fast mode: new test vector every 100 clocks = 1 us
    parameter integer SLOW_STEP = 4           // slow mode: new test vector every 4 updates = 4 s
)(
    input  wire        clk,
    input  wire [15:0] sw,
    output wire [15:0] led,
    output wire [7:0]  ja,
    output wire [7:0]  jb,
    output wire [3:0]  servo     // servo headers: 0 = cin, 1 = cout, 2 = sum[3], 3 = trigger
);
    // ---- synchronise switches
    reg [15:0] sw_s0 = 0, sw_s = 0;
    always @(posedge clk) begin sw_s0 <= sw; sw_s <= sw_s0; end
    wire fast  = sw_s[13];
    wire scope = sw_s[15];
    wire sweep = sw_s[14];

    // ---- clock enable: every cycle (fast) or once per 1/SLOW_HZ seconds (slow)
    localparam integer SLOW_DIV = CLK_HZ / SLOW_HZ;
    reg [31:0] div = 0;
    reg        slow_tick = 0;
    always @(posedge clk) begin
        slow_tick <= 1'b0;
        if (div >= SLOW_DIV - 1) begin div <= 0; slow_tick <= 1'b1; end
        else div <= div + 1;
    end
    wire ce = fast ? 1'b1 : slow_tick;
    reg  ce_d = 0;                      // ce of the previous cycle (used only by the testbench)
    always @(posedge clk) ce_d <= ce;

    // ---- pattern generator (advances only on enabled cycles)
    reg [31:0] cnt = 0;
    reg [8:0]  vec = 0;
    reg        tgl = 0, trig = 0;
    wire [31:0] step = fast ? FAST_STEP : SLOW_STEP;
    always @(posedge clk) begin
        trig <= 1'b0;
        if (ce) begin
            if (cnt >= step - 1) begin
                cnt  <= 0;
                tgl  <= ~tgl;
                vec  <= vec + 1'b1;
                trig <= sweep ? (vec == 9'h1FF) : ~tgl;
            end else cnt <= cnt + 1;
        end
    end

    wire [3:0] a   = scope ? (sweep ? vec[3:0] : 4'b1111) : sw_s[3:0];
    wire [3:0] b   = scope ? (sweep ? vec[7:4] : 4'b0000) : sw_s[7:4];
    wire       cin = scope ? (sweep ? vec[8]   : tgl)     : sw_s[8];

    // ---- Fig. 1(i): input registers (LAUNCH) -> CLA -> output registers (CAPTURE)
    reg [3:0] a_r = 0, b_r = 0;  reg cin_r = 0;
    reg [3:0] sum = 0;           reg cout  = 0;
    wire [3:0] s_w;              wire c_w;
    always @(posedge clk) if (ce) begin a_r <= a; b_r <= b; cin_r <= cin; end
    (* keep_hierarchy = "yes" *) cla4 u_cla (.a(a_r), .b(b_r), .cin(cin_r), .sum(s_w), .cout(c_w));
    always @(posedge clk) if (ce) begin sum <= s_w; cout <= c_w; end

    // ---- update indicator: in slow mode LD12 flashes for 0.1 s at every update
    reg [31:0] blink = 0;
    always @(posedge clk)
        if (slow_tick) blink <= CLK_HZ / 10; else if (blink != 0) blink <= blink - 1;
    wire upd_led = fast ? 1'b1 : (blink != 0);

    assign led = {scope, sweep & scope, fast, upd_led, 5'b0, cin_r, cin, cout, sum};
    assign ja  = {{2{trig}}, {2{sum[3]}}, {2{cout}}, {2{cin}}};
    assign jb  = {{2{a[0]}}, {2{sum[2]}}, {2{sum[1]}}, {2{sum[0]}}};
    assign servo = {trig, sum[3], cout, cin};   // same scope signals on the 4 servo headers
endmodule
