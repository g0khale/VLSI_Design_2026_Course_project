// ============================================================================
// top_simd_fpga.v -- Boolean board wrapper for Part II (SIMD-reconfigurable 8-bit adder)
// Aditya Mandar Gokhale, 2025102108
//
// Circuits (both built, same registered structure as Part I: input regs -> adder -> output regs)
//   simd_adder8   : CLA0 -> carry_gate -> CLA1   (simd_mode selects 8-bit / dual 4-bit)
//   cla8_baseline : CLA0 -> CLA1 directly         (for comparison)
//
// Buttons (debounced):
//   BTN0  held      = cin = 1
//   BTN1  press     = toggle SIMD_MODE            (LD13 on = dual 4-bit mode)
//   BTN2  press     = toggle LED view: SIMD adder / baseline   (LD14 on = baseline shown)
//   BTN3  press     = toggle MANUAL / SCOPE mode  (LD15 on = scope mode)
//
// MANUAL mode: a = SW7..SW0, b = SW15..SW8, cin = BTN0
//   LD7..LD0 = sum[7:0],  LD8 = cout_lo (carry out of CLA0 = C4),  LD9 = cout (C8)
//
// SCOPE mode (built-in pattern generator, 1 new vector every 1 us):
//   SW0 = 0 : WORST CASE  A = FF, B = 00, cin = 500 kHz square wave
//             mode 0: S7..S0 and C8 toggle (carry ripples through both CLAs + gate)
//             mode 1: only the low lane toggles (S3..S0, C4); S7..S4 stay 1111, C8 stays 0
//   SW0 = 1 : SWEEP  {cin, b, a} counts through all 2^17 combinations (1 us each)
//
// Oscilloscope header (each signal on BOTH pins of a P/N pair):
//   JA pair 1 = cin           JA pair 2 = S7 (SIMD adder)
//   JA pair 3 = C8 (SIMD)     JA pair 4 = C4 / cout_lo (SIMD)
//   JB pair 1 = S7 (baseline) JB pair 2 = C8 (baseline)
//   JB pair 3 = simd_mode     JB pair 4 = trigger (cin rising / sweep start)
// ============================================================================
`timescale 1ns / 1ps
module top_simd_fpga #(
    parameter integer CLK_HZ  = 100_000_000,
    parameter integer TEST_HZ = 1_000_000,
    parameter integer DEB_MS  = 10
)(
    input  wire        clk,
    input  wire [3:0]  btn,
    input  wire [15:0] sw,
    output wire [15:0] led,
    output wire [7:0]  ja,
    output wire [7:0]  jb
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

    // ---------------- pattern generator
    localparam integer STEP = CLK_HZ / TEST_HZ;
    reg [31:0] cnt = 0;
    reg [16:0] vec = 0;
    reg        tgl = 0, trig = 0;
    wire sweep = sw_s[0];
    always @(posedge clk) begin
        trig <= 1'b0;
        if (cnt >= STEP - 1) begin
            cnt <= 0; tgl <= ~tgl; vec <= vec + 1'b1;
            trig <= sweep ? (vec == 17'h1FFFF) : ~tgl;
        end else cnt <= cnt + 1;
    end

    wire [7:0] a   = scope ? (sweep ? vec[7:0]  : 8'hFF) : sw_s[7:0];
    wire [7:0] b   = scope ? (sweep ? vec[15:8] : 8'h00) : sw_s[15:8];
    wire       cin = scope ? (sweep ? vec[16]   : tgl)   : b_db[0];

    // ---------------- input registers
    reg [7:0] a_r = 0, b_r = 0; reg cin_r = 0, mode_r = 0;
    always @(posedge clk) begin a_r <= a; b_r <= b; cin_r <= cin; mode_r <= simd_mode; end

    // ---------------- the two adders
    wire [7:0] s_simd, s_base; wire co_lo, co_simd, co_base;
    (* keep_hierarchy = "yes" *) simd_adder8 u_simd (.a(a_r), .b(b_r), .cin(cin_r), .simd_mode(mode_r),
                                                     .sum(s_simd), .cout_lo(co_lo), .cout(co_simd));
    (* keep_hierarchy = "yes" *) cla8_baseline u_base (.a(a_r), .b(b_r), .cin(cin_r), .sum(s_base), .cout(co_base));

    // ---------------- output registers
    reg [7:0] s_simd_r = 0, s_base_r = 0; reg co_lo_r = 0, co_simd_r = 0, co_base_r = 0;
    always @(posedge clk) begin
        s_simd_r <= s_simd; co_lo_r <= co_lo; co_simd_r <= co_simd;
        s_base_r <= s_base; co_base_r <= co_base;
    end

    // ---------------- outputs
    wire [7:0] s_show  = show_base ? s_base_r  : s_simd_r;
    wire       c8_show = show_base ? co_base_r : co_simd_r;
    assign led = {scope, show_base, simd_mode, 3'b000, c8_show, co_lo_r, s_show};
    assign ja  = {{2{co_lo_r}}, {2{co_simd_r}}, {2{s_simd_r[7]}}, {2{cin}}};
    assign jb  = {{2{trig}}, {2{simd_mode}}, {2{co_base_r}}, {2{s_base_r[7]}}};
endmodule
