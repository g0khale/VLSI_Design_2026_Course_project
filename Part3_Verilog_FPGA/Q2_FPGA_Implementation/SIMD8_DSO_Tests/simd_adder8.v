`timescale 1ns / 1ps
module carry_gate (
    input  wire cout0,
    input  wire simd_mode,
    output wire c_mid
);
    assign c_mid = cout0 & ~simd_mode;
endmodule

module simd_adder8 (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire       cin,
    input  wire       simd_mode,
    output wire [7:0] sum,
    output wire       cout_lo,
    output wire       cout
);
    wire c_mid;
    cla4       u_cla0 (.a(a[3:0]), .b(b[3:0]), .cin(cin),   .sum(sum[3:0]), .cout(cout_lo));
    carry_gate u_gate (.cout0(cout_lo), .simd_mode(simd_mode), .c_mid(c_mid));
    cla4       u_cla1 (.a(a[7:4]), .b(b[7:4]), .cin(c_mid), .sum(sum[7:4]), .cout(cout));
endmodule

module cla8_baseline (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire       cin,
    output wire [7:0] sum,
    output wire       cout
);
    wire c_mid;
    cla4 u_cla0 (.a(a[3:0]), .b(b[3:0]), .cin(cin),   .sum(sum[3:0]), .cout(c_mid));
    cla4 u_cla1 (.a(a[7:4]), .b(b[7:4]), .cin(c_mid), .sum(sum[7:4]), .cout(cout));
endmodule
