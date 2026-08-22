/*
  UM6507-CPU, A very light version of 6507 CPU in Verilog
  Copyright (C) 2025-2026 Cidorvan Leite

  This program is free software: you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation, either version 3 of the License, or
  (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  You should have received a copy of the GNU General Public License
  along with this program.  If not, see [http://www.gnu.org/licenses/].
*/


`timescale 1ns / 1ps
`default_nettype none


module UM6507_DB_MUXER(
    output reg  [7:0] OUT = 8'hFF,
    input  wire [7:0] DB, PCL, PCH, SB_BUS, P, ACC,
    input  wire DL_DB, PCL_DB, PCH_DB, SB_DB, P_DB, AC_DB
);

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
    output reg  [7:0] OUT = 8'hFF,
    input  wire [7:0] DB, PCH, ACC, S, X, Y, ALU,
    input  wire DL_DB, SB_DB, PCH_ADH, SB_ADH, S_SB, X_SB, Y_SB, ADD_SB, AC_SB
);

    always @ (*) begin
        OUT = 8'hFF;
        if (SB_DB & DL_DB)
            OUT = OUT & DB;
        if (SB_ADH & PCH_ADH)
            OUT = OUT & PCH;
        if (S_SB)
            OUT = OUT & S;
        if (X_SB)
            OUT = OUT & X;
        if (Y_SB)
            OUT = OUT & Y;
        if (ADD_SB)
            OUT = OUT & ALU;
        else if (AC_SB)
            OUT = OUT & ACC;
    end

endmodule


module UM6507_ADH_MUXER(
    output wire [7:0] OUT,
    input  wire [7:0] DB_IN, PCH, SB_BUS,
    input  wire DL_ADH, SB_ADH, PCH_ADH, ZERO_ADH, ONE_ADH, BRK_T5, BRK_T6
);

    assign OUT =
        BRK_T5 | BRK_T6 ? 8'hFF :
        DL_ADH ? DB_IN :
        SB_ADH & !PCH_ADH ? SB_BUS :
        ZERO_ADH ? 8'h00 :
        ONE_ADH ? 8'h01 :
        PCH;

endmodule


module UM6507_ADL_MUXER(
    output wire [7:0] OUT,
    input  wire [7:0] DB_IN, PCL, S, ALU,
    input  wire DL_ADL, S_ADL, ADD_ADL, BRK_T5, BRK_T6, BRK_RST
);

    assign OUT =
        BRK_T5 | BRK_T6 ? { 6'b111111, ~BRK_RST, BRK_T6 } :
        DL_ADL ? DB_IN :
        S_ADL ? S :
        ADD_ADL ? ALU :
        PCL;

endmodule