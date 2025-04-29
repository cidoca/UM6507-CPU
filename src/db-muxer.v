`timescale 1ns / 1ps
`default_nettype none


module UM6507_DB_MUXER(
    output reg  [7:0] OUT,
    input  wire [7:0] DB, PCL, PCH, SB_BUS, P, ACC,
    input  wire DL_DB, PCL_DB, PCH_DB, SB_DB, P_DB, AC_DB
);

//    assign OUT =
//        DL_DB ? DB :
//        PCL_DB ? PCL :
//        PCH_DB ? PCH :
//        SB_DB ? SB_BUS :
//        P_DB ? P :
//        AC_SB ? ACC :
//        8'hFF;

    always @ (*) begin
        OUT = 8'hFF;
        if (DL_DB)
            OUT = OUT & DB;
        if (PCL_DB)
            OUT = OUT & PCL;
        if (PCH_DB)
            OUT = OUT & PCH;
        if (SB_DB)
            OUT = OUT & SB_BUS;
        if (P_DB)
            OUT = OUT & P;
        if (AC_DB)
            OUT = OUT & ACC;
    end

endmodule


module UM6507_SB_MUXER(
    output reg  [7:0] OUT,
    input  wire [7:0] DB, ACC, S, X, Y, ALU,
    input  wire DL_DB, SB_DB, S_SB, X_SB, Y_SB, ADD_SB, AC_SB
);

//    assign OUT =
//        DL_DB & SB_DB ? DB :
//        S_SB ? S :
//        X_SB ? X :
//        Y_SB ? Y :
//        ADD_SB ? ALU :
//        AC_SB ? ACC :
//        8'hFF;

    always @ (*) begin
        OUT = 8'hFF;
        if (SB_DB & DL_DB)
            OUT = OUT & DB;
        if (S_SB)
            OUT = OUT & S;
        if (X_SB)
            OUT = OUT & X;
        if (Y_SB)
            OUT = OUT & Y;
        if (ADD_SB)
            OUT = OUT & ALU;
        if (AC_SB)
            OUT = OUT & ACC;
    end

endmodule


module UM6507_ADH_MUXER(
    output wire [7:0] OUT,
    input  wire [7:0] DB_IN, PCH, SB_BUS,
    input  wire DL_ADH, SB_ADH, ZERO_ADH, ONE_ADH, RESET    // PCH_ADH
);

    assign OUT =
        RESET ? 0 : //8'hFF :
        DL_ADH ? DB_IN :
        SB_ADH ? SB_BUS :
        ZERO_ADH ? 8'h00 :
        ONE_ADH ? 8'h01 :
        PCH;

endmodule


module UM6507_ADL_MUXER(
    output wire [7:0] OUT,
    input  wire [7:0] DB_IN, PCL, S, ALU,
    input  wire DL_ADL, S_ADL, ADD_ADL, RESET  // PCL_ADL
);

    assign OUT =
        RESET ? 0 : //8'hFC :
        DL_ADL ? DB_IN :
        S_ADL ? S :
        ADD_ADL ? ALU :
        PCL;

endmodule