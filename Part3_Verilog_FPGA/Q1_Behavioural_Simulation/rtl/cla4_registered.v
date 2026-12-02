`timescale 1ns / 1ps
module cla4_registered (
    input  wire       clk,
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire       cin,
    output reg  [3:0] sum,
    output reg        cout
);
    reg  [3:0] a_r, b_r;
    reg        cin_r;
    wire [3:0] s_w;
    wire       c_w;

    always @(posedge clk) begin
        a_r   <= a;
        b_r   <= b;
        cin_r <= cin;
    end

    cla4 u_cla (.a(a_r), .b(b_r), .cin(cin_r), .sum(s_w), .cout(c_w));

    always @(posedge clk) begin
        sum  <= s_w;
        cout <= c_w;
    end
endmodule
