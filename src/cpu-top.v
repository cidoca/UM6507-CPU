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


module UM6507_TOP(
    output wire RW,
    output wire [15:0] ADDRESS,
    output wire [7:0] DB_OUT,
    input  wire [7:0] DB_IN,
    input  wire RDY, CLK, RST

    ////////////// DEBUG ///////////////
//    , output wire [15:0] PC_DBG
//    , output wire [7:0] S_OUT_DBG, X_OUT_DBG, Y_OUT_DBG, A_OUT_DBG, P_DBG
//    , output wire [7:0] IR_DBG, SB_BUS_DBG, ADL_BUS_DBG, ADH_BUS_DBG
//    , output wire [7:0] ALU_OUT_DBG //, DAA_OUT_DBG
//    , output wire [5:0] T_DBG
//    , output wire INC_PC_DBG, SB_DB_DBG
//    , output wire ADL_ADD_DBG, ADD_ADL_DBG, DL_ADH_DBG, DL_ADL_DBG
////    , output wire BTKN_DBG, nBFW_DBG
////    , output wire S_SB_DBG, SB_S_DBG, S_ADL_DBG
////    , output wire SB_Y_DBG, SB_X_DBG, Y_SB_DBG, X_SB_DBG
////    , output wire TA_DBG, TM_DBG, TW_DBG, RMW_DBG
//    , output wire C_IN_DBG, C_OUT_DBG, PXC_DBG //, HC_OUT_DBG, DAA_DBG, DSA_DBG
//    , output wire ZERO_ADD_DBG, ZERO_ADH_DBG
);

    wire [7:0] DB_BUS, SB_BUS, ADH_BUS, ADL_BUS;

    assign DB_OUT = DB_BUS;

    wire [5:0] T;
    wire BRK_RST, TM, TW, TW_DELAY, nTA, RMW, WR, BRK_T6, WR_DELAY, BRK_T5, PCL_DB, PCH_DB, T1S, LAST_CYCLE;
    UM6507_STATES t(T, BRK_RST, TM, TW, TW_DELAY, WR_DELAY, BRK_T6, PCL_DB, nTA, RMW, WR, BRK_T5, PCH_DB, T1S,
        LAST_CYCLE, RDY, CLK, RST);

    wire [7:0] IR;
    UM6507_FETCH_IR ir(IR, DB_IN, T[1], RDY, CLK, BRK_RST);

    wire [7:0] PCL_OUT, PCH_OUT;
    wire ADL_PCL, ADH_PCH, INC_PC;
    UM6507_PROGRAM_COUNTER pc(PCL_OUT, PCH_OUT, ADL_BUS, ADH_BUS, ADL_PCL, ADH_PCH, INC_PC, RDY, CLK);

    wire ADH_ABH, ADL_ABL;
    UM6507_REGISTER abh(ADDRESS[15:8], ADH_BUS, ADH_ABH, RDY, CLK);
    UM6507_REGISTER abl(ADDRESS[7:0], ADL_BUS, ADL_ABL, RDY, CLK);

    wire [7:0] ALU_OUT;
    wire DAA, DSA, V_OUT, HC_OUT, C_OUT, PXC, JSR_T5, nDB_ADD, ADL_ADD, ZERO_ADD, C_IN, AND, OR, XOR, LSR;
    UM6507_ALU alu(ALU_OUT, V_OUT, HC_OUT, C_OUT, PXC, DB_BUS, ADL_BUS, SB_BUS, A_OUT,
        JSR_T5, nDB_ADD, ADL_ADD, ZERO_ADD, AC_SB, ADD_SB, AND, OR, XOR, LSR, C_IN, DAA,
        RDY, CLK);

    wire [7:0] DAA_OUT;
    UM6507_DECIMAL_ADJUST_ADDER daa(DAA_OUT, SB_BUS, DAA, DSA, C_OUT, HC_OUT);

    wire SB_S, SB_X, SB_Y, SB_AC;
    wire [7:0] S_OUT, X_OUT, Y_OUT, A_OUT;
    UM6507_REGISTER rS(S_OUT, SB_BUS, SB_S, 1, CLK);
    UM6507_REGISTER rX(X_OUT, SB_BUS, SB_X, 1, CLK);
    UM6507_REGISTER rY(Y_OUT, SB_BUS, SB_Y, 1, CLK);
    UM6507_REGISTER rA(A_OUT, DAA_OUT, SB_AC, 1, CLK);

    wire [7:0] P_OUT;
    wire DB7_N, DB6_V, DB_ZDIC, DBZ_Z, CLV, AVR_V, ACR_C, IR5_D, IR5_I, IR5_C;
    UM6507_FLAGS flags(P_OUT, DB_BUS, CLV, AVR_V, ACR_C, IR5_D, IR5_I, IR5_C, V_OUT, C_OUT, IR[5], DB7_N, DB6_V,
        DB_ZDIC, DBZ_Z, BRK_T6, RDY, CLK);

    wire BR, nBFW, BTKN;
    BRANCH_CONTROL bc(nBFW, BTKN, T1S, T, DB_IN, IR, P_OUT, C_OUT, BR, CLK);

    wire DL_DB, SB_DB, PCH_ADH, S_SB, X_SB, Y_SB, ADD_SB, AC_SB;
    UM6507_SB_MUXER sbMux(SB_BUS, DB_IN, PCH_OUT, A_OUT, S_OUT, X_OUT, Y_OUT, ALU_OUT, DL_DB, SB_DB, PCH_ADH, SB_ADH,
        S_SB, X_SB, Y_SB, ADD_SB, AC_SB);

    wire P_DB, AC_DB;
    UM6507_DB_MUXER dbMux(DB_BUS, DB_IN, PCL_OUT, PCH_OUT, SB_BUS, P_OUT, A_OUT, DL_DB, PCL_DB, PCH_DB, SB_DB, P_DB,
        AC_DB);

    wire DL_ADL, S_ADL, ADD_ADL;
    UM6507_ADL_MUXER adlMux(ADL_BUS, DB_IN, PCL_OUT, S_OUT, ALU_OUT, DL_ADL, S_ADL, ADD_ADL, BRK_T5, BRK_T6, BRK_RST);

    wire DL_ADH, SB_ADH, ZERO_ADH, ONE_ADH;
    UM6507_ADH_MUXER adhMux(ADH_BUS, DB_IN, PCH_OUT, SB_BUS, DL_ADH, SB_ADH, PCH_ADH, ZERO_ADH, ONE_ADH, BRK_T5,
        BRK_T6);

    UM6507_LOGIC_PLA lp(RW, nTA, RMW, WR, PCH_DB, LAST_CYCLE, BR, ADL_PCL, ADH_PCH, INC_PC, ADH_ABH, ADL_ABL, JSR_T5,
        nDB_ADD, ADL_ADD, ZERO_ADD, AND, OR, XOR, LSR, C_IN, DAA, DSA, SB_S, SB_X, SB_Y, SB_AC, DL_DB, SB_DB, PCH_ADH,
        SB_ADH, S_SB, X_SB, Y_SB, ADD_SB, AC_SB, P_DB, AC_DB, DL_ADL, S_ADL, ADD_ADL, DL_ADH, ZERO_ADH, ONE_ADH, CLV,
        AVR_V, ACR_C, IR5_D, IR5_I, IR5_C, DB7_N, DB6_V, DB_ZDIC, DBZ_Z, BRK_T5, IR, DB_IN, P_OUT, T, WR_DELAY,
        BRK_T6, TM, TW, TW_DELAY, C_OUT, PXC, nBFW, T1S, PCL_DB, RDY, BRK_RST);

    ////////////// DEBUG ///////////////
//    assign PC_DBG = { PCH_OUT, PCL_OUT };
//    assign S_OUT_DBG = S_OUT, X_OUT_DBG = X_OUT, Y_OUT_DBG = Y_OUT, A_OUT_DBG = A_OUT, P_DBG = P_OUT;
//    assign IR_DBG = IR, SB_BUS_DBG = SB_BUS, ADH_BUS_DBG = ADH_BUS, ADL_BUS_DBG = ADL_BUS;
//    assign ALU_OUT_DBG = ALU_OUT; //, DAA_OUT_DBG = DAA_OUT;
//    assign T_DBG = T;
//    assign INC_PC_DBG = INC_PC, SB_DB_DBG = SB_DB;
//    assign ADL_ADD_DBG = ADL_ADD, ADD_ADL_DBG = ADD_ADL, DL_ADH_DBG = DL_ADH, DL_ADL_DBG = DL_ADL;
////    assign BTKN_DBG = BTKN, nBFW_DBG = nBFW;
////    assign S_SB_DBG = S_SB, SB_S_DBG = SB_S, S_ADL_DBG = S_ADL;
////    assign SB_Y_DBG = SB_Y, SB_X_DBG = SB_X, Y_SB_DBG = Y_SB, X_SB_DBG = X_SB;
////    assign TA_DBG = TA, TM_DBG = TM, TW_DBG = TW, RMW_DBG = RMW;
//    assign C_IN_DBG = C_IN, C_OUT_DBG = C_OUT, PXC_DBG = PXC; //, HC_OUT_DBG = HC_OUT, DAA_DBG = DAA, DSA_DBG = DSA;
//    assign ZERO_ADD_DBG = ZERO_ADD, ZERO_ADH_DBG = ZERO_ADH;

endmodule


module UM6507_REGISTER(
    output reg  [7:0] DOUT = 0,
    input  wire [7:0] DIN,
    input  wire LOAD, RDY, CLK
);

    always @ (negedge CLK)
        if (RDY & LOAD)
            DOUT <= DIN;

endmodule


module UM6507_FETCH_IR(
    output reg  [7:0] DOUT = 8'hEA,
    input  wire [7:0] DIN,
    input  wire LOAD, RDY, CLK, RST
);

    always @ (negedge CLK)
        if ((LOAD & RDY) | RST)
            DOUT <= !RST ? DIN : 8'h00;     // Force BRK on reset

endmodule


module UM6507_DECIMAL_ADJUST_ADDER(
    output wire [7:0] OUT,
    input  wire [7:0] IN,
    input  wire DAA, DSA, C, HC
);

    assign OUT[7:4] = DAA &  C ? IN[7:4] + 6 :
                      DSA & !C ? IN[7:4] + 10 :
                      IN[7:4];
    assign OUT[3:0] = DAA &  HC ? IN[3:0] + 6 :
                      DSA & !HC ? IN[3:0] + 10 :
                      IN[3:0];

endmodule


module UM6507_STATES(
    output reg  [5:0] T = 0,
    output reg  BRK_RST = 0, TM = 0, TW = 0, TW_DELAY = 0, WR_DELAY = 0, BRK_T6 = 0, PCL_DB = 0,
    input  wire nTA, RMW, WR, BRK_T5, PCH_DB, T1S, LAST_CYCLE, RDY, CLK, RST
);

    reg SYNC_RST = 0;

    always @ (negedge CLK) begin
        SYNC_RST <= RST;
        if (SYNC_RST)
            BRK_RST <= 1;
        else if (BRK_T6)
            BRK_RST <= 0;
    end

    always @ (negedge CLK)
        if (SYNC_RST)
            T <= 6'b000010;
        else if (RDY) begin
            T[5:3] <= LAST_CYCLE | T1S | T[0] ? 3'b000 : T[4:2];
            T[2] <= T[1];
            T[1] <= T[0] | T1S;
            T[0] <= LAST_CYCLE;
        end

    always @ (negedge CLK)
        if (SYNC_RST) begin
            WR_DELAY <= 0;
            TM <= 0;
            TW <= 0;
            TW_DELAY <= 0;
            BRK_T6 <= 0;
            PCL_DB <= 0;
        end else if (RDY) begin
            WR_DELAY <= WR;
            TM <= RMW & !nTA;
            TW <= TM;
            TW_DELAY <= TW;
            BRK_T6 <= BRK_T5;
            PCL_DB <= PCH_DB;
        end

endmodule


module UM6507_PROGRAM_COUNTER(
    output wire [7:0] PCL, PCH,
    input  wire [7:0] ADL, ADH,
    input  wire ADL_PCL, ADH_PCH, INC, RDY, CLK
);

    reg [15:0] PC = 0;
    wire [15:0] INC_PC = PC + 1;

    assign PCL = INC ? INC_PC[7:0] : PC[7:0];
    assign PCH = INC ? INC_PC[15:8] : PC[15:8];

    always @ (negedge CLK)
        if (RDY) begin
            if (INC)
                PC <= INC_PC;
            if (ADL_PCL)
                PC[7:0] <= ADL;
            if (ADH_PCH)
                PC[15:8] <= ADH;
        end

endmodule


// DB bus is busy on JSR_T5 writing PCL out, so we need a workaround for an empty bus
// SB bus is busy when DCP writes Acc and ALU at the same time
module UM6507_ALU(
    output reg  [7:0] OUT = 0,
    output reg  V_OUT = 0, HC_OUT = 0, C_OUT = 0, PXC = 0,
    input  wire [7:0] DB_BUS, ADL_BUS, SB_BUS, ACC,
    input  wire JSR_T5, nDB_ADD, ADL_ADD, ZERO_ADD, AC_SB, ADD_SB,
    input  wire AND, OR, XOR, LSR, C_IN, DAA, RDY, CLK
);

    wire [7:0] A_IN = ZERO_ADD ? 8'h00 : (AC_SB & ADD_SB ? ACC : SB_BUS);
    wire [7:0] B_IN = JSR_T5 ? 8'h00 : (nDB_ADD ? ~DB_BUS : (ADL_ADD ? ADL_BUS : DB_BUS));

    wire [4:0] LOW_SUM = A_IN[3:0] + B_IN[3:0] + C_IN;
    wire HC = LOW_SUM[4] | (DAA && LOW_SUM >= 10);
    wire [4:0] HIGH_SUM = A_IN[7:4] + B_IN[7:4] + HC;

    always @ (negedge CLK)
        if (RDY) begin
            OUT <= AND ? A_IN & B_IN :
                   OR  ? A_IN | B_IN :
                   XOR ? A_IN ^ B_IN :
                   LSR ? { C_IN, A_IN[7:1] } :
                   { HIGH_SUM[3:0], LOW_SUM[3:0] };

            V_OUT <= (A_IN[7] ~^ B_IN[7]) & (A_IN[7] ^ HIGH_SUM[3]);
            HC_OUT <= DAA ? LOW_SUM >= 10 : LOW_SUM[4];
            C_OUT <= LSR ? A_IN[0] : DAA ? (HIGH_SUM >= 10) : HIGH_SUM[4];
            PXC <= C_OUT;
        end

endmodule


module UM6507_FLAGS(
    output wire [7:0] OUT,
    input  wire [7:0] DB_BUS,
    input  wire CLV, AVR_V, ACR_C, IR5_D, IR5_I, IR5_C, AVR, ACR, IR5, DB7_N, DB6_V, DB_ZDIC, DBZ_Z, BRK_T6, RDY, CLK
);

    reg N = 0, V = 0, D = 0, I = 0, Z = 0, C = 0;

    assign OUT = { N, V, 2'b11, D, I, Z, C };

    always @ (negedge CLK)
        if (RDY) begin
            if (DB7_N)
                N <= DB_BUS[7];
            if (CLV | AVR_V | DB6_V)
                V <= ~(CLV | (AVR_V & !AVR) | (DB6_V & !DB_BUS[6]));
            if (IR5_D | DB_ZDIC)
                D <= ~((IR5_D & !IR5) | (DB_ZDIC & !DB_BUS[3]));
            if (IR5_I | DB_ZDIC | BRK_T6)
                I <= ~((IR5_I & !IR5) | (DB_ZDIC & !DB_BUS[2])) | BRK_T6;
            if (DBZ_Z | DB_ZDIC)
                Z <= ~((DBZ_Z & (DB_BUS != 8'h00)) | (DB_ZDIC & !DB_BUS[1]));
            if (IR5_C | ACR_C | DB_ZDIC)
                C <= ~((IR5_C & !IR5) | (ACR_C & !ACR) | (DB_ZDIC & !DB_BUS[0]));
        end

endmodule


module BRANCH_CONTROL(
    output reg  nBFW = 0,
    output wire BTKN, T1S,
    input  wire [5:0] T,
    input  wire [7:0] DB, IR, P,
    input  wire C_OUT, BR, CLK
);

    always @ (negedge CLK)
        if (BR & T[2])
            nBFW <= DB[7];

    assign BTKN =
        (IR[7:6] == 2'b00 && IR[5] == P[7]) ||  // BPL/BMI Negative
        (IR[7:6] == 2'b01 && IR[5] == P[6]) ||  // BVC/BVS Overflow
        (IR[7:6] == 2'b10 && IR[5] == P[0]) ||  // BCC/BCS Carry
        (IR[7:6] == 2'b11 && IR[5] == P[1]);    // BNE/BEQ Zero

    assign T1S = BR & ((T[2] & !BTKN) | (T[3] && nBFW == C_OUT));

endmodule
