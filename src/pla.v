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


module UM6507_PLA(
    output wire PRE_2CYCLES,
    output wire STACK, IMPL, CLV, IR5_D,
    output wire AVR_V, CMP, DB_PS, BIT_T0, BIT_T1, nTA, IR5_C, IR5_I, ACR_C, RMW,
    output wire JSR, EOI, PS_DB, WR, JMP, JRB, ADXY_T3, EOIC,
    output wire RTS, WREA, BR, ADXY2, PCH, ZPG, PCOUT, LSR, AC_DB,
    output wire PGX, PGCR, AND, SB_AC, SHFT, AC_SB,
    output wire ADC_SBC, SBC, ASRL, NOT_DB, RTS_I, SET_C, OR, ADD_0, DLDB, XOR,
    output wire INC, NO_ABH, ADL_ADD, NO_ADL, BRK, STKOP, S_ADL,
    output wire SB_Y, S_SB, SB_X, TXS, X_SB,
    output wire Y_SB, STXY,
    input  wire [7:0] IR, DB_IN,
    input  wire [5:0] T_IN,
    input  wire TW, TW_DELAY
);

    wire [5:0] T = ~T_IN;

    // Predecode for 2 cyles
    wire PD0 =  DB_IN[1] |  DB_IN[4] |  DB_IN[7];
    wire PD1 = !DB_IN[0] & !DB_IN[2] &  DB_IN[3];
    wire PD2 =  DB_IN[0] & !DB_IN[2] &  DB_IN[3] & !DB_IN[4];
    wire PD3 = !DB_IN[0] & !DB_IN[2] & !DB_IN[3] & !DB_IN[4] & DB_IN[7];
    assign PRE_2CYCLES = T_IN[1] & ((PD0 & PD1) | PD2 | PD3);

    // 138 - 129
    assign STACK    = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |                    IR[7]);
    assign IMPL     = !( IR[0] |           IR[2] | !IR[3]);

    assign CLV      = !( IR[0] |  IR[1] |  IR[2] | !IR[3] | !IR[4] | !IR[5] |  IR[6] | !IR[7]);

    wire ADXY_T4    = !(                           !IR[3] | !IR[4] |                            T[4]);
    wire IND_T5     = !(!IR[0] |           IR[2] |  IR[3] |                                     T[5]);
    wire ZPD_T2     = !(                  !IR[2] |  IR[3] |  IR[4] |                            T[2]);
    wire AD_T3      = !(                  !IR[2] | !IR[3] |  IR[4] |                            T[3]);

    assign IR5_D    = !( IR[0] |  IR[1] |  IR[2] | !IR[3] | !IR[4] |          !IR[6] | !IR[7] | T[0]);

    // 128 - 112
    wire CPXY_ZP_T1 = !( IR[0] |  IR[1] |           IR[3] |  IR[4] |          !IR[6] | !IR[7] | T[1]);
    wire SHIFT_A_T1 = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] |                    IR[7] | T[1]);
    wire CPXY_AD_T1 = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |          !IR[6] | !IR[7] | T[1]);
    wire CMP_T1     = !(!IR[0] |                                      IR[5] | !IR[6] | !IR[7] | T[1]);
    wire ADC_SBC_T1 = !(!IR[0] |                                     !IR[5] | !IR[6] |          T[1]);
    assign AVR_V = ADC_SBC_T1;
    assign CMP = CPXY_ZP_T1 | CPXY_AD_T1 | CMP_T1;

    wire RTI        = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |  IR[5] | !IR[6] |  IR[7]);
    wire PLP_T0     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] |  IR[6] |  IR[7] | T[0]);
    assign DB_PS = (RTI & !T[4]) | PLP_T0;

    assign BIT_T0   = !( IR[0] |  IR[1] | !IR[2] |           IR[4] | !IR[5] |  IR[6] |  IR[7] | T[0]);
    assign BIT_T1   = !( IR[0] |  IR[1] | !IR[2] |           IR[4] | !IR[5] |  IR[6] |  IR[7] | T[1]);

    wire ZPDXY_T3   = !(                  !IR[2] |  IR[3] | !IR[4] |                            T[3]);
    assign nTA = !(ADXY_T4 | IND_T5 | ZPD_T2 | AD_T3 | ZPDXY_T3);

    assign IR5_C    = !( IR[0] |  IR[1] |  IR[2] | !IR[3] | !IR[4] |           IR[6] |  IR[7] | T[0]);
    assign IR5_I    = !( IR[0] |  IR[1] |  IR[2] | !IR[3] | !IR[4] |          !IR[6] |  IR[7] | T[0]);

    wire ASL_ROL    = !(         !IR[1] |                                      IR[6] |  IR[7]);
    wire LR_DI      = !(         !IR[1] |                                     !IR[6]);
    assign RMW = ASL_ROL | LR_DI;

    wire SHIFT_RMW  = !(         !IR[1] |                                               IR[7]);
    assign ACR_C = CPXY_ZP_T1 | SHIFT_A_T1 | CPXY_AD_T1 | CMP_T1 | ADC_SBC_T1 | (SHIFT_RMW & TW_DELAY);

    wire PLP_PLA_T3 = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] |           IR[7] | T[3]);
    wire JMP_AD_T2  = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |  IR[5] | !IR[6] |  IR[7] | T[2]);

    // 111 - 94
    assign JSR      = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] | !IR[5] |  IR[6] |  IR[7]);

    wire RTS_I_T5   = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |          !IR[6] |  IR[7] | T[5]);
    wire JMP_T4     = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |          !IR[6] |  IR[7] | T[4]);
    wire PHP_PHA_T2 = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |           IR[7] | T[2]);
    assign EOI = PLP_PLA_T3 | JMP_AD_T2 | (JSR & !T[5]) | RTS_I_T5 | JMP_T4 | PHP_PHA_T2;

    wire PHP_T2     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |  IR[6] |  IR[7] | T[0]);  // T[2]
    assign PS_DB = PHP_T2 | (BRK & !T[5]);  // BRK_T4

    wire STAXY_TA   = !(                                              IR[5] |  IR[6] | !IR[7] | nTA);
    assign WR = STAXY_TA | TW | PHP_PHA_T2 | (BRK & !T[4]); // TM

    assign JMP      = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |          !IR[6] |  IR[7]);

    wire BRK_RTI    = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |  IR[5] |           IR[7]);
    assign JRB = JMP | JSR | BRK_RTI;

    wire ADXY_T3_2  = !(                           !IR[3] | !IR[4] |                            T[3]);
    wire INDY_T4    = !(!IR[0] |           IR[2] |  IR[3] | !IR[4] |                            T[4]);
    assign ADXY_T3  = !(                           !IR[3] |                                     T[3] | STACK);

    wire INDX_T5    = !(!IR[0] |           IR[2] |  IR[3] |  IR[4] |                            T[5]);
    wire STAXY      = !(                                              IR[5] |  IR[6] | !IR[7]);
    assign EOIC = (ADXY_T3_2 | INDY_T4) & !RMW & !STAXY;

    // 93 - 77
    assign RTS      = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] | !IR[5] | !IR[6] |  IR[7]);
    assign WREA = INDY_T4 | ADXY_T3 | INDX_T5 | (RTS & !T[5]);

    assign BR       = !( IR[0] |  IR[1] |  IR[2] |  IR[3] | !IR[4]);

    wire ADXY_T2    = !(                           !IR[3] |                                     T[2] | STACK);
    assign ADXY2 = ADXY_T2;
    assign PCH = ADXY_T2 | (BR & !T[0]) | (RTS & !T[5]);

    wire GP1_T2     = !(!IR[0] |           IR[2] |  IR[3] |                                     T[2]);
    wire STA_TA     = !(!IR[0] |                                      IR[5] |  IR[6] | !IR[7] | T[0]);  // TA
    wire ZPD_XY_T2  = !(                  !IR[2] |  IR[3] |                                     T[2]);
    assign ZPG = GP1_T2 | ZPD_XY_T2;

    assign PCOUT = (JSR & !T[4]) | (BRK & !T[3]); // JSR_T3 | BRK_T2

    wire LSR_ROR_TM = !(         !IR[1] |                                     !IR[6] |  IR[7] | !TW);   // TM
    wire LSRRORA_T0 = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] |          !IR[6] |  IR[7] | T[0]);
    assign LSR = LSR_ROR_TM | LSRRORA_T0;

    wire PHA_T2     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] | !IR[6] |  IR[7] | T[0]);  // T[2]
    assign AC_DB = STA_TA | PHA_T2;

    // 76 - 58
    wire INDY_T5    = !(!IR[0] |           IR[2] |  IR[3] | !IR[4] |                            T[5]);
    assign PGX = (BR & !T[0]) | INDY_T5 | ADXY_T4;
    assign PGCR = INDY_T5 | ADXY_T4;

    wire AND_T0     = !(!IR[0] |                                     !IR[5] |  IR[6] |  IR[7] | T[0]);
    assign AND = AND_T0 | BIT_T0;

    wire TAX_T0     = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] |  IR[6] | !IR[7] | T[0]);
    wire TAY_T0     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] |  IR[6] | !IR[7] | T[0]);
    wire GP1_T0     = !(!IR[0] |                                                                T[0]);

    wire LDA_T0     = !(!IR[0] |                                     !IR[5] |  IR[6] | !IR[7] | T[0]);
    wire PLA_T0     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] | !IR[6] |  IR[7] | T[0]);
    wire TXA_T0     = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |  IR[6] | !IR[7] | T[0]);
    wire ROLRORA_T1 = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] |                    IR[7] | T[1]);
    wire AND_ORA_T1 = !(!IR[0] |                                                        IR[7] | T[1]);
    wire TYA_T0     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] | !IR[4] |  IR[5] |  IR[6] | !IR[7] | T[0]);
    assign SB_AC = LDA_T0 | PLA_T0 | TXA_T0 | ROLRORA_T1 | ADC_SBC_T1 | AND_ORA_T1 | TYA_T0;

    wire A_R_L_R_T0 = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] |                    IR[7] | T[0]);
    wire ASL_ROL_TM = !(         !IR[1] |                                      IR[6] |  IR[7] | !TW);   // TM
    assign SHFT = A_R_L_R_T0 | ASL_ROL_TM | LSR_ROR_TM;
    assign AC_SB = BIT_T0 | TAX_T0 | TAY_T0 | (GP1_T0 & !LDA_T0) | A_R_L_R_T0;

    // 56 - 32
    wire ROL_ROR    = !(         !IR[1] |                            !IR[5] |           IR[7]);
    wire ADC_SBC_T0 = !(!IR[0] |                                     !IR[5] | !IR[6] |          T[0]);
    assign ADC_SBC = ADC_SBC_T0 | ADC_SBC_T1;
    assign ASRL = ROL_ROR | ADC_SBC_T0;

    wire SBC_T0     = !(!IR[0] |                                     !IR[5] | !IR[6] | !IR[7] | T[0]);
    wire SBC_T1     = !(!IR[0] |                                     !IR[5] | !IR[6] | !IR[7] | T[1]);
    assign SBC = SBC_T0 | SBC_T1;

    wire CMP_T0     = !(!IR[0] |                                      IR[5] | !IR[6] | !IR[7] | T[0]);
    wire CP_INXY_T0 = !( IR[0] |  IR[1] |                    IR[4] |          !IR[6] | !IR[7] | T[0]);
    assign NOT_DB = SBC_T0 | CMP_T0 | CP_INXY_T0; // JSR_T5

    wire INDY_T3    = !(!IR[0] |           IR[2] |  IR[3] | !IR[4] |                            T[3]);
    wire INDX_T4    = !(!IR[0] |           IR[2] |  IR[3] |  IR[4] |                            T[4]);
    assign RTS_I    = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |          !IR[6] |  IR[7]);

    wire JMP_T3     = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |          !IR[6] |  IR[7] | T[3]);
    assign SET_C = CMP_T0 | CP_INXY_T0 | JMP_T3;

    wire ORA_T0     = !(!IR[0] |                                      IR[5] |  IR[6] |  IR[7] | T[0]);
    assign OR = ORA_T0;

    wire AD_T2      = !(                  !IR[2] | !IR[3] |  IR[4] |                            T[2]);
    wire INC_TM     = !(         !IR[1] |                            !IR[5] | !IR[6] | !IR[7] | !TW);   // TM
    wire PLP_PLA    = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] |           IR[7]);
    assign ADD_0 = INDX_T4 | RTS_I | AD_T2 | (JSR & !T[2]) | JMP;
    assign DLDB = JMP_T4 | INDY_T3 | INDX_T4 | RTS_I | (JSR & !T[2]) | (BR & !T[2]) | INC;

    wire EOR_T0     = !(!IR[0] |                                      IR[5] | !IR[6] |  IR[7] | T[0]);
    assign XOR = EOR_T0;

    // 31 - 24
    wire INDY_T2    = !(!IR[0] |           IR[2] |  IR[3] | !IR[4] |                            T[2]);
    wire INDX_T3    = !(!IR[0] |           IR[2] |  IR[3] |  IR[4] |                            T[3]);
    assign INC = INC_TM | PLP_PLA | ADXY_T3_2 | INDY_T2 | INDY_T4 | INDX_T3;

    wire BRK_JSR_T4 = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |           IR[6] |  IR[7] | T[4]);
    wire BRJP_T3    = !( IR[0] |  IR[1] |                    IR[4] |                    IR[7] | T[3]);
    wire BRJP_T2    = !( IR[0] |  IR[1] |  IR[2] |           IR[4] |                    IR[7] | T[2]);
    wire ZP_T2      = !(                            IR[3] |                                     T[2]);
    assign ADL_ADD = INDX_T3 | (RTI & !T[4]) | BRK_JSR_T4 | BRJP_T3 | BRJP_T2 | (ZP_T2 & T[0]);
    assign NO_ADL = INDX_T5 | (JMP & !T[0]) | !T[3] | !T[4] | ((RTS | RTI) & !T[5]) | (BRK_RTI & !T[0]);
    assign S_ADL = BRJP_T2 | (JSR & !T[0]);

    wire PHP_PHA_T0 = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |           IR[7] | T[0]);
    assign BRK      = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |  IR[5] |  IR[6] |  IR[7]);
    assign STKOP = PLP_PLA_T3 | (RTS & !T[4]) | PHP_PHA_T0 | (BRK_RTI & !T[5]) | (JSR & !T[0]);

    wire BJR        = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |                    IR[7]);
    assign NO_ABH = ZPDXY_T3 | INDX_T3 | INDX_T4 | PLP_PLA_T3 | JMP_T4 | INDY_T3 | (BJR & (!T[3] | !T[4])) |
        (RTI & !T[5]);

    // 23 - 9
    wire LDY_T0     = !( IR[0] |  IR[1] |                    IR[4] | !IR[5] |  IR[6] | !IR[7] | T[0]);
    wire LDY2_T0    = !( IR[0] |  IR[1] | !IR[2] |                   !IR[5] |  IR[6] | !IR[7] | T[0]);
    wire INY_DEY_T1 = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |          !IR[7] | T[1]);
    assign SB_Y = LDY_T0 | LDY2_T0 | INY_DEY_T1;

    wire TSX_T0     = !(         !IR[1] |  IR[2] | !IR[3] | !IR[4] | !IR[5] |  IR[6] | !IR[7] | T[0]);
    assign S_SB = TSX_T0;

    wire INX_T1     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] | !IR[6] | !IR[7] | T[1]);
    wire DEX_T1     = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] | !IR[6] | !IR[7] | T[1]);
    wire LDX_T0     = !(         !IR[1] |                            !IR[5] |  IR[6] | !IR[7] | T[0]);
    assign SB_X = TSX_T0 | INX_T1 | DEX_T1 | LDX_T0;

    wire TXS_T0     = !(         !IR[1] |  IR[2] | !IR[3] | !IR[4] |  IR[5] |  IR[6] | !IR[7] | T[0]);
    assign TXS = TXS_T0;

    wire STX_TA     = !(         !IR[1] |                             IR[5] |  IR[6] | !IR[7] | T[0]);  // TA
    wire CPX_INX_T0 = !( IR[0] |  IR[1] |                    IR[4] | !IR[5] | !IR[6] | !IR[7] | T[0]);
    wire DEX_T0     = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] | !IR[6] | !IR[7] | T[0]);
    wire INDX_T2    = !(!IR[0] |           IR[2] |  IR[3] |  IR[4] |                            T[2]);
    wire ANYX_T2    = !(                  !IR[2] |          !IR[4] |                            T[2]);
    wire LDX_STX    = !(         !IR[1] |                                      IR[6] | !IR[7]);
    assign X_SB = TXS_T0 | STX_TA | CPX_INX_T0 | DEX_T0 | TXA_T0 | INDX_T2 | (ANYX_T2 & !LDX_STX);

    // 7 - 2
    wire CPY_INY_T0 = !( IR[0] |  IR[1] |                    IR[4] |  IR[5] | !IR[6] | !IR[7] | T[0]);
    wire INY_DEY_T0 = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |          !IR[7] | T[0]);
    wire ADY_T2     = !(!IR[0] |           IR[2] | !IR[3] | !IR[4] |                            T[2]);
    wire STY_TA     = !( IR[0] |  IR[1] | !IR[2] |                    IR[5] |  IR[6] | !IR[7] | T[0]); // TA
    assign Y_SB = CPY_INY_T0 | TYA_T0 | INY_DEY_T0 | ADY_T2 | INDY_T3 | STY_TA | (ANYX_T2 & LDX_STX);
    assign STXY = STX_TA | STY_TA;

endmodule


module UM6507_LOGIC_PLA(
    output wire RW, nTA, RMW, WR, PCH_DB, LAST_CYCLE, BR, ADL_PCL, ADH_PCH, INC_PC, ADH_ABH, ADL_ABL, JSR_T5, nDB_ADD,
    output wire ADL_ADD, ZERO_ADD, AND, OR, XOR, LSR, C_IN, DAA, DSA, SB_S, SB_X, SB_Y, SB_AC, DL_DB, SB_DB, PCH_ADH,
    output wire SB_ADH, S_SB, X_SB, Y_SB, ADD_SB, AC_SB, P_DB, AC_DB, DL_ADL, S_ADL, ADD_ADL, DL_ADH, ZERO_ADH,
    output wire ONE_ADH, CLV, AVR_V, ACR_C, IR5_D, IR5_I, IR5_C, DB7_N, DB6_V, DB_ZDIC, DBZ_Z, BRK_T5,
    input  wire [7:0] IR, DB_IN, P_OUT,
    input  wire [5:0] T,
    input  wire WR_DELAY, BRK_T6, TM, TW, TW_DELAY, C_OUT, PXC, nBFW, T1S, PCL_DB, RDY, RST
);

    wire PRE_2CYCLES, STACK, IMPL, CMP, DB_PS, BIT_T0, BIT_T1;
    wire JSR, EOI, JMP, JRB, ADXY_T3, EOIC, RTS, WREA, ADXY2, PCH, ZPG, SHFT, ADC_SBC;
    wire SBC, ASRL, NOT_DB, RTS_I, SET_C, INC, NO_ABH, NO_ADL, BRK, STKOP, TXS, PGX, PGCR, ADD_0, DLDB, STXY;
    UM6507_PLA pla(
        PRE_2CYCLES,
        STACK, IMPL, CLV, IR5_D,
        AVR_V, CMP, DB_PS, BIT_T0, BIT_T1, nTA, IR5_C, IR5_I, ACR_C, RMW,
        JSR, EOI, P_DB, WR, JMP, JRB, ADXY_T3, EOIC,
        RTS, WREA, BR, ADXY2, PCH, ZPG, PCH_DB, LSR, AC_DB,
        PGX, PGCR, AND, SB_AC, SHFT, AC_SB,
        ADC_SBC, SBC, ASRL, NOT_DB, RTS_I, SET_C, OR, ADD_0, DLDB, XOR,
        INC, NO_ABH, ADL_ADD, NO_ADL, BRK, STKOP, S_ADL,
        SB_Y, S_SB, SB_X, TXS, X_SB,
        Y_SB, STXY,
        IR, DB_IN, T, TW, TW_DELAY);

    assign RW = RST | !RDY | !(WR_DELAY | PCH_DB | PCL_DB);
    assign JSR_T5 = JSR & T[5];
    assign BRK_T5 = BRK & T[5];
    assign ADL_ABL = !(TM | TW | PGCR);
    assign ADH_ABH = !(TM | TW | NO_ABH | (!PXC & PGX & !BR));
    assign DL_DB = !WR_DELAY & (TW | !((IMPL & !STACK) | !(T[0] | ADXY2)) | DLDB | BRK_T6);
    assign SB_DB = SHFT | STXY | (JSR & T[2]) | CMP | (!AND & (SB_AC | SB_Y | SB_X | BIT_T1 | TW_DELAY)) | (BR & T[2]);
    assign nDB_ADD = NOT_DB | (BR & T[3] & !nBFW);
    assign INC_PC = !RST & (T[1] | (T[2] & !IMPL) | ADXY_T3 | (RTS & T[0]));
    assign C_IN = INC | SET_C | (ASRL & P_OUT[0] & (T[0] | TW)) | (BR & T[3] & !nBFW) | (RTS_I & ADL_ADD);
    assign ADD_SB = T[1] | STKOP | TW_DELAY | PGX | JSR_T5;
    assign SB_S = TXS | STKOP | (JSR & T[2]);
    assign DB7_N = ACR_C | SB_AC | SB_X | SB_Y | BIT_T0 | DB_PS | TW_DELAY;
    assign DBZ_Z = ACR_C | SB_AC | SB_X | SB_Y | BIT_T1 | TW_DELAY;
    assign DB6_V = BIT_T0 | DB_PS;
    assign DB_ZDIC = DB_PS;
    assign DAA = P_OUT[3] & ADC_SBC & !SBC;
    assign DSA = P_OUT[3] & SBC;
    assign DL_ADL = ZPG;
    assign DL_ADH = WREA | (JRB & T[0]);
    assign ZERO_ADH = ZPG;
    assign ONE_ADH = S_ADL;
    assign ZERO_ADD = INC | ADD_0 | BRK_T6;
    assign ADD_ADL = NO_ADL; // & !PGX;
    assign SB_ADH = (BR & T[3]) | PGX;
    assign PCH_ADH = BR & T[3];
    assign ADL_PCL = T[0] | (BR & T[3]) | (RTS & T[5]);
    assign ADH_PCH = T[0] | PCH;
    assign LAST_CYCLE = (PRE_2CYCLES & !RST) | EOI | (EOIC & !C_OUT) | (BR & T[3] & !T1S) | (!nTA & !RMW & !JMP) |
        TW | BRK_T6;

endmodule
