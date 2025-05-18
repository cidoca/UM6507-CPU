`timescale 1ns / 1ps
`default_nettype none


module UM6507_PLA(
    output wire PRE_2CYCLES,
    output wire STACK, IMPL, CLV, IR5_D,
    output wire AVR_V, CMP, DB_PS, BIT_T0, BIT_T1, nTA, IR5_C, ACR_C, RMW,
    output wire EOI, PS_DB, nWR, JMP, JRB, ADXY_T3, EOIC,
    output wire RTS_T5, WREA, BR, ADXY2, PCH, ZPG, LSR, AC_DB,
    output wire PGX, PGCR, AND, SB_AC, S_ADL, SHFT, AC_SB,
    output wire ADC_SBC, SBC, ASRL, NOT_DB, SET_C, OR, ADD_0, DLDB, XOR,
    output wire INC, NO_ABH, ADL_ADD, NO_ADL, STKOP,
    output wire SB_Y, S_SB, SB_X, TXS, X_SB,
    output wire Y_SB, STXY,
    input  wire [7:0] IR, DB_IN,
    input  wire [5:0] T_IN,
    input  wire TM, TW, TW_DELAY    // TODO: remove TM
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

    wire RTI_T4     = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |  IR[5] | !IR[6] |  IR[7] | T[4]);
    wire PLP_T0     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] |  IR[6] |  IR[7] | T[0]);
    assign DB_PS = RTI_T4 | PLP_T0;

    assign BIT_T0   = !( IR[0] |  IR[1] | !IR[2] |           IR[4] | !IR[5] |  IR[6] |  IR[7] | T[0]);
    assign BIT_T1   = !( IR[0] |  IR[1] | !IR[2] |           IR[4] | !IR[5] |  IR[6] |  IR[7] | T[1]);

    wire ZPDXY_T3   = !(                  !IR[2] |  IR[3] | !IR[4] |                            T[3]);
    assign nTA = !(ADXY_T4 | IND_T5 | ZPD_T2 | AD_T3 | ZPDXY_T3);

    assign IR5_C    = !( IR[0] |  IR[1] |  IR[2] | !IR[3] | !IR[4] |           IR[6] |  IR[7] | T[0]);

    wire ASL_ROL_T  = !(         !IR[1] |                                      IR[6] |  IR[7]);
    wire LR_DI_T    = !(         !IR[1] |                                     !IR[6]);
    assign RMW = ASL_ROL_T | LR_DI_T;

    wire SHIFT_RMW  = !(         !IR[1] |                                               IR[7]);
    assign ACR_C = CPXY_ZP_T1 | SHIFT_A_T1 | CPXY_AD_T1 | CMP_T1 | ADC_SBC_T1 | (SHIFT_RMW & TW_DELAY);

    wire PLP_PLA_T3 = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] |           IR[7] | T[3]);
    wire JMP_AD_T2  = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |  IR[5] | !IR[6] |  IR[7] | T[2]);

    // 111 - 94
    wire JSR_T5     = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] | !IR[5] |  IR[6] |  IR[7] | T[5]);
    wire RTS_I_T5   = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |          !IR[6] |  IR[7] | T[5]);
    wire JMP_T4     = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |          !IR[6] |  IR[7] | T[4]);
    wire PHP_PHA_T2 = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |           IR[7] | T[2]);
    assign EOI = PLP_PLA_T3 | JMP_AD_T2 | JSR_T5 | RTS_I_T5 | JMP_T4 | PHP_PHA_T2;

    wire PHP_T2     = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |  IR[6] |  IR[7] | T[0]);  // T[2]
    assign PS_DB = PHP_T2; // BRK_T4

    wire STAXY_TA   = !(                                              IR[5] |  IR[6] | !IR[7] | nTA);
    assign nWR = !(STAXY_TA | TW | PHP_PHA_T2); // TM | BRK_T4

    wire JMP_T      = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |          !IR[6] |  IR[7]);
    assign JMP = JMP_T;

    wire JSR_T      = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] | !IR[5] |  IR[6] |  IR[7]);
    wire BRK_RTI_T  = !( IR[0] |  IR[1] |           IR[3] |  IR[4] |  IR[5] |           IR[7]);
    assign JRB = (JMP_T | JSR_T | BRK_RTI_T) & !T[0];

    wire ADXY_T3_2  = !(                           !IR[3] | !IR[4] |                            T[3]);
    wire INDY_T4    = !(!IR[0] |           IR[2] |  IR[3] | !IR[4] |                            T[4]);
    assign ADXY_T3  = !(                           !IR[3] |                                     T[3] | STACK);

    wire INDX_T5    = !(!IR[0] |           IR[2] |  IR[3] |  IR[4] |                            T[5]);
    wire STAXY      = !(                                              IR[5] |  IR[6] | !IR[7]);
    assign EOIC = (ADXY_T3_2 | INDY_T4) & !RMW & !STAXY;

    // 93 - 77
    assign RTS_T5   = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] | !IR[5] | !IR[6] |  IR[7] | T[5]);
    assign WREA = INDY_T4 | ADXY_T3 | INDX_T5;

    assign BR       = !( IR[0] |  IR[1] |  IR[2] |  IR[3] | !IR[4]);

    wire ADXY_T2    = !(                           !IR[3] |                                     T[2] | STACK);
    assign ADXY2 = ADXY_T2;
    assign PCH = ADXY_T2 | (BR & !T[0]) | RTS_T5;

    wire GP1_T2     = !(!IR[0] |           IR[2] |  IR[3] |                                     T[2]);
    wire STA_TA     = !(!IR[0] |                                      IR[5] |  IR[6] | !IR[7] | T[0]);  // TA
    wire ZPD_XY_T2  = !(                  !IR[2] |  IR[3] |                                     T[2]);
    assign ZPG = GP1_T2 | ZPD_XY_T2;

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
    assign S_ADL    = !( IR[0] |  IR[1] |  IR[2] |           IR[4] |                    IR[7] | T[2]);

    wire A_R_L_R_T0 = !(         !IR[1] |  IR[2] | !IR[3] |  IR[4] |                    IR[7] | T[0]);
    wire ASL_ROL_TM = !(         !IR[1] |                                      IR[6] |  IR[7] | !TW);   // TM
    assign SHFT = A_R_L_R_T0 | ASL_ROL_TM | LSR_ROR_TM;
    assign AC_SB = BIT_T0 | TAX_T0 | TAY_T0 | (GP1_T0 & !LDA_T0) | A_R_L_R_T0;

    // 56 - 32
    wire ROL_ROR_T  = !(         !IR[1] |                            !IR[5] |           IR[7]);
    wire ADC_SBC_T0 = !(!IR[0] |                                     !IR[5] | !IR[6] |          T[0]);
    assign ADC_SBC = ADC_SBC_T0 | ADC_SBC_T1;
    assign ASRL = ROL_ROR_T | ADC_SBC_T0;

    wire SBC_T0     = !(!IR[0] |                                     !IR[5] | !IR[6] | !IR[7] | T[0]);
    wire SBC_T1     = !(!IR[0] |                                     !IR[5] | !IR[6] | !IR[7] | T[1]);
    assign SBC = SBC_T0 | SBC_T1;

    wire CMP_T0     = !(!IR[0] |                                      IR[5] | !IR[6] | !IR[7] | T[0]);
    wire CP_INXY_T0 = !( IR[0] |  IR[1] |                    IR[4] |          !IR[6] | !IR[7] | T[0]);
    assign NOT_DB = SBC_T0 | JSR_T5 | CMP_T0 | CP_INXY_T0;

    wire INDY_T3    = !(!IR[0] |           IR[2] |  IR[3] | !IR[4] |                            T[3]);
    wire INDX_T4    = !(!IR[0] |           IR[2] |  IR[3] |  IR[4] |                            T[4]);
    wire RTS_I_T    = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |          !IR[6] |  IR[7]);
    wire JMP_T3     = !( IR[0] |  IR[1] | !IR[2] | !IR[3] |  IR[4] |          !IR[6] |  IR[7] | T[3]);
    assign SET_C = CMP_T0 | CP_INXY_T0 | JMP_T3;

    wire ORA_T0     = !(!IR[0] |                                      IR[5] |  IR[6] |  IR[7] | T[0]);
    assign OR = ORA_T0;

    wire AD_T2      = !(                  !IR[2] | !IR[3] |  IR[4] |                            T[2]);
    wire JSR_T2     = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] | !IR[5] |  IR[6] |  IR[7] | T[2]);
    wire INC_TM     = !(         !IR[1] |                            !IR[5] | !IR[6] | !IR[7] | !TW);   // TM
    wire PLP_PLA    = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] | !IR[5] |           IR[7]);
    assign ADD_0 = INDX_T4 | RTS_I_T | AD_T2 | JSR_T2 | JMP_T;
    assign DLDB = JMP_T4 | INDY_T3 | INDX_T4 | RTS_I_T | JSR_T2 | (BR & !T[2]) | INC;

    wire EOR_T0     = !(!IR[0] |                                      IR[5] | !IR[6] |  IR[7] | T[0]);
    assign XOR = EOR_T0;

    // 31 - 24
    wire ADXY_T3_2  = !(                           !IR[3] | !IR[4] |                            T[3]);
    wire INDY_T2    = !(!IR[0] |           IR[2] |  IR[3] | !IR[4] |                            T[2]);
    wire INDX_T3    = !(!IR[0] |           IR[2] |  IR[3] |  IR[4] |                            T[3]);
    assign INC = INC_TM | PLP_PLA | ADXY_T3_2 | INDY_T2 | INDY_T4 | INDX_T3;

    wire BRK_JSR_T4 = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |           IR[6] |  IR[7] | T[4]);
    wire BRJP_T2    = !( IR[0] |  IR[1] |  IR[2] |           IR[4] |                    IR[7] | T[2]);
    wire ZP_T2      = !(                            IR[3] |                                     T[2]);
    assign ADL_ADD = INDX_T3 | RTI_T4 | BRK_JSR_T4 | JMP_T3 | BRJP_T2 | (ZP_T2 & T[0]);    // CHECK THIS
    assign NO_ADL = INDX_T5 | (JMP_T & !T[0]) | !T[3] | !T[4];    // RTI_T0 | RTS_T5

    wire RTI_T5     = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] |  IR[5] | !IR[6] |  IR[7] | T[5]);
    wire RTS_T4     = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] | !IR[5] | !IR[6] |  IR[7] | T[4]);
    wire PHP_PHA_T0 = !( IR[0] |  IR[1] |  IR[2] | !IR[3] |  IR[4] |  IR[5] |           IR[7] | T[0]);
    wire JSR_T0     = !( IR[0] |  IR[1] |  IR[2] |  IR[3] |  IR[4] | !IR[5] |  IR[6] |  IR[7] | T[0]);
    assign STKOP = RTI_T5 | PLP_PLA_T3 | RTS_T4 | PHP_PHA_T0 | JSR_T0; // BRK_T5
    assign NO_ABH = ZPDXY_T3 | INDX_T3 | INDX_T4 | PLP_PLA_T3 | JMP_T4 | INDY_T3; // WORKAROUND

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
