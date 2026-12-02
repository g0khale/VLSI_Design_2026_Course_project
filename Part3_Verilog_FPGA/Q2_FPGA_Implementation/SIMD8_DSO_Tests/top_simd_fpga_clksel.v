// ============================================================================
// top_simd_fpga_clksel.v -- Boolean board wrapper for Part II (SIMD 8-bit adder)
//                           with a CLOCK-SPEED switch and SERVO-header scope outputs
// Aditya Mandar Gokhale, 2025102108
//
// Circuits (same registered structure as Part I: input regs -> adder -> output regs)
//   simd_adder8   : CLA0 -> carry_gate -> CLA1   (simd_mode selects 8-bit / dual 4-bit)
//   cla8_baseline : CLA0 -> CLA1 directly         (for comparison)
//
// Buttons (debounced):
//   BTN0  held  = cin = 1 (manual mode only)
//   BTN1  press = toggle SIMD_MODE                (LD13 on = dual 4-bit mode)
//   BTN2  press = toggle view SIMD / baseline     (LD14 on = baseline shown on LEDs + SERVO1/2)
//   BTN3  press = toggle MANUAL / SCOPE mode      (LD15 on = scope mode)
//
// MANUAL mode (LD15 off): a = SW7..SW0, b = SW15..SW8, cin = BTN0.
//   Registers run at 100 MHz (all 16 switches are data, so SW13 is just b[5] here).
//
// SCOPE mode (LD15 on): switches are NOT data any more, they become controls:
//   SW13 = REGISTER CLOCK SPEED   up = 100 MHz (every clock edge, LD12 on)
//                                 down = 1 Hz clock enable (LD12 off, LD11 flashes each update)
//   SW14 = pattern                down = WORST CASE: A = FF, B = 00, cin = square wave
//                                 up   = SWEEP of all 2^17 {cin,b,a} (LD10 on)
//   Fast clock: a new vector every 1 us (cin = 500 kHz square wave).
//   Slow clock: a new vector every 4 s  (watch launch/capture on the LEDs).
//   Worst case, mode 0 (8-bit): FF+00+cin -> C8 follows cin, S7..S0 are NOT cin
//   Worst case, mode 1 (dual) : low lane F+0+cin -> C4 follows cin, S3..S0 = NOT cin;
//                               high lane F+0+0 -> S7..S4 stay 1111, C8 stays 0
//
// SERVO headers (signal pin of each 3-pin header; GND pin = probe ground):
//   SERVO0 = cin (into the input register)    SERVO1 = C8 (of the adder shown, BTN2)
//   SERVO2 = S7  (of the adder shown, BTN2)   SERVO3 = C4 (carry out of CLA0, SIMD adder)
// PMOD JA/JB: unchanged from top_simd_fpga.v (JB pair 4 = trigger).
// ============================================================================
`timescale 1ns / 1ps
module top_simd_fpga_clksel #(
    parameter integer CLK_HZ    = 100_000_000,
    parameter integer SLOW_HZ   = 1,
    parameter integer FAST_STEP = 100,     // fast: new vector every 100 clocks = 1 us
    parameter integer SLOW_STEP = 4,       // slow: new vector every 4 updates = 4 s
    parameter integer DEB_MS    = 10
)(
    input  wire        clk,
    input  wire [3:0]  btn,
    input  wire [15:0] sw,
    output wire [15:0] led,
    output wire [7:0]  ja,
    output wire [7:0]  jb,
    output wire [3:0]  servo
);
    // ---------------- switch sync + button debounce
    reg [15:0] sw_s0 = 0, sw_s = 0;
    reg [3:0]  b_s0 = 0, b_s1 = 0, b_db = 0, b_prev = 0;
    localparam integer DEB_CNT = (CLK_HZ / 1000) * DEB_MS;
    reg [31:0] dcnt = 0;
    always @(posedge clk) begin
        sw_s0 <= sw; sw_s <= sw_s0;
        b_s0 <= btn; b_s1 <= b_s0;
        if (dcnt >= DEB_CNT - 1) begin dcnt <= 0; b_db <= b_s1; end
        else dcnt <= dcnt + 1;
        b_prev <= b_db;
    end
    wire [3:0] press = b_db & ~b_prev;
    reg simd_mode = 1'b0, show_base = 1'b0, scope = 1'b0;
    always @(posedge clk) begin
        if (press[1]) simd_mode <= ~simd_mode;
        if (press[2]) show_base <= ~show_base;
        if (press[3]) scope     <= ~scope;
    end
    wire sweep = scope & sw_s[14];
    wire fast  = ~scope | sw_s[13];          // manual mode always fast

    // ---------------- clock enable: every cycle (fast) or once per second (slow)
    localparam integer SLOW_DIV = CLK_HZ / SLOW_HZ;
    reg [31:0] div = 0;
    reg        slow_tick = 0;
    always @(posedge clk) begin
        slow_tick <= 1'b0;
        if (div >= SLOW_DIV - 1) begin div <= 0; slow_tick <= 1'b1; end
        else div <= div + 1;
    end
    wire ce = fast ? 1'b1 : slow_tick;
    reg  ce_d = 0;                            // used only by the testbench
    always @(posedge clk) ce_d <= ce;

    // ---------------- pattern generator (advances only on enabled cycles)
    reg [31:0] cnt = 0;
    reg [16:0] vec = 0;
    reg        tgl = 0, trig = 0;
    wire [31:0] step = fast ? FAST_STEP : SLOW_STEP;
    always @(posedge clk) begin
        trig <= 1'b0;
        if (ce) begin
            if (cnt >= step - 1) begin
                cnt <= 0; tgl <= ~tgl; vec <= vec + 1'b1;
                trig <= sweep ? (vec == 17'h1FFFF) : ~tgl;
            end else cnt <= cnt + 1;
        end
    end

    wire [7:0] a   = scope ? (sweep ? vec[7:0]  : 8'hFF) : sw_s[7:0];
    wire [7:0] b   = scope ? (sweep ? vec[15:8] : 8'h00) : sw_s[15:8];
    wire       cin = scope ? (sweep ? vec[16]   : tgl)   : b_db[0];

    // ---------------- input registers (LAUNCH)
    reg [7:0] a_r = 0, b_r = 0; reg cin_r = 0, mode_r = 0;
    always @(posedge clk) if (ce) begin a_r <= a; b_r <= b; cin_r <= cin; mode_r <= simd_mode; end

    // ---------------- the two adders
    wire [7:0] s_simd, s_base; wire co_lo, co_simd, co_base;
    (* keep_hierarchy = "yes" *) simd_adder8 u_simd (.a(a_r), .b(b_r), .cin(cin_r), .simd_mode(mode_r),
                                                     .sum(s_simd), .cout_lo(co_lo), .cout(co_simd));
    (* keep_hierarchy = "yes" *) cla8_baseline u_base (.a(a_r), .b(b_r), .cin(cin_r), .sum(s_base), .cout(co_base));

    // ---------------- output registers (CAPTURE)
    reg [7:0] s_simd_r = 0, s_base_r = 0; reg co_lo_r = 0, co_simd_r = 0, co_base_r = 0;
    always @(posedge clk) if (ce) begin
        s_simd_r <= s_simd; co_lo_r <= co_lo; co_simd_r <= co_simd;
        s_base_r <= s_base; co_base_r <= co_base;
    end

    // ---------------- slow-mode update indicator (LD11 flashes 0.1 s per update)
    reg [31:0] blink = 0;
    always @(posedge clk)
        if (slow_tick) blink <= CLK_HZ / 10; else if (blink != 0) blink <= blink - 1;
    wire upd_led = fast ? 1'b1 : (blink != 0);

    // ---------------- outputs
    wire [7:0] s_show  = show_base ? s_base_r  : s_simd_r;
    wire       c8_show = show_base ? co_base_r : co_simd_r;
    assign led   = {scope, show_base, simd_mode, fast & scope, upd_led & scope, sweep, c8_show, co_lo_r, s_show};
    assign ja    = {{2{co_lo_r}}, {2{co_simd_r}}, {2{s_simd_r[7]}}, {2{cin}}};
    assign jb    = {{2{trig}}, {2{simd_mode}}, {2{co_base_r}}, {2{s_base_r[7]}}};
    assign servo = {co_lo_r, s_show[7], c8_show, cin};
endmodule
