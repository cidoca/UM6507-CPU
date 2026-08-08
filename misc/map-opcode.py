OPCODE_MAP = [
    'BRK impl', 'ORA X,ind', '*JAM ', '*SLO X,ind', '*NOP zpg', 'ORA zpg', 'ASL zpg', '*SLO zpg', 'PHP impl', 'ORA #', 'ASL A', '*ANC #', '*NOP abs', 'ORA abs', 'ASL abs', '*SLO abs',
    'BPL rel',  'ORA ind,Y', '*JAM ', '*SLO ind,Y', '*NOP zpg,X', 'ORA zpg,X', 'ASL zpg,X', '*SLO zpg,X', 'CLC impl', 'ORA abs,Y', '*NOP impl', '*SLO abs,Y', '*NOP abs,X', 'ORA abs,X', 'ASL abs,X', '*SLO abs,X',
    'JSR abs',  'AND X,ind', '*JAM ', '*RLA X,ind', 'BIT zpg', 'AND zpg', 'ROL zpg', '*RLA zpg', 'PLP impl', 'AND #', 'ROL A', '*ANC #', 'BIT abs', 'AND abs', 'ROL abs', '*RLA abs',
    'BMI rel',  'AND ind,Y', '*JAM ', '*RLA ind,Y', '*NOP zpg,X', 'AND zpg,X', 'ROL zpg,X', '*RLA zpg,X', 'SEC impl', 'AND abs,Y', '*NOP impl', '*RLA abs,Y', '*NOP abs,X', 'AND abs,X', 'ROL abs,X', '*RLA abs,X',
    'RTI impl', 'EOR X,ind', '*JAM ', '*SRE X,ind', '*NOP zpg', 'EOR zpg', 'LSR zpg', '*SRE zpg', 'PHA impl', 'EOR #', 'LSR A', '*ALR #', 'JMP abs', 'EOR abs', 'LSR abs', '*SRE abs',
    'BVC rel',  'EOR ind,Y', '*JAM ', '*SRE ind,Y', '*NOP zpg,X', 'EOR zpg,X', 'LSR zpg,X', '*SRE zpg,X', 'CLI impl', 'EOR abs,Y', '*NOP impl', '*SRE abs,Y', '*NOP abs,X', 'EOR abs,X', 'LSR abs,X', '*SRE abs,X',
    'RTS impl', 'ADC X,ind', '*JAM ', '*RRA X,ind', '*NOP zpg', 'ADC zpg', 'ROR zpg', '*RRA zpg', 'PLA impl', 'ADC #', 'ROR A', '*ARR #', 'JMP ind', 'ADC abs', 'ROR abs', '*RRA abs',
    'BVS rel',  'ADC ind,Y', '*JAM ', '*RRA ind,Y', '*NOP zpg,X', 'ADC zpg,X', 'ROR zpg,X', '*RRA zpg,X', 'SEI impl', 'ADC abs,Y', '*NOP impl', '*RRA abs,Y', '*NOP abs,X', 'ADC abs,X', 'ROR abs,X', '*RRA abs,X',
    '*NOP #',   'STA X,ind', '*NOP #', '*SAX X,ind', 'STY zpg', 'STA zpg', 'STX zpg', '*SAX zpg', 'DEY impl', '*NOP #', 'TXA impl', '*ANE #', 'STY abs', 'STA abs', 'STX abs', '*SAX abs',
    'BCC rel',  'STA ind,Y', '*JAM ', '*SHA ind,Y', 'STY zpg,X', 'STA zpg,X', 'STX zpg,Y', '*SAX zpg,Y', 'TYA impl', 'STA abs,Y', 'TXS impl', '*TAS abs,Y', '*SHY abs,X', 'STA abs,X', '*SHX abs,Y', '*SHA abs,Y',
    'LDY #',    'LDA X,ind', 'LDX #', '*LAX X,ind', 'LDY zpg', 'LDA zpg', 'LDX zpg', '*LAX zpg', 'TAY impl', 'LDA #', 'TAX impl', '*LXA #', 'LDY abs', 'LDA abs', 'LDX abs', '*LAX abs',
    'BCS rel',  'LDA ind,Y', '*JAM ', '*LAX ind,Y', 'LDY zpg,X', 'LDA zpg,X', 'LDX zpg,Y', '*LAX zpg,Y', 'CLV impl', 'LDA abs,Y', 'TSX impl', '*LAS abs,Y', 'LDY abs,X', 'LDA abs,X', 'LDX abs,Y', '*LAX abs,Y',
    'CPY #',    'CMP X,ind', '*NOP #', '*DCP X,ind', 'CPY zpg', 'CMP zpg', 'DEC zpg', '*DCP zpg', 'INY impl', 'CMP #', 'DEX impl', '*SBX #', 'CPY abs', 'CMP abs', 'DEC abs', '*DCP abs',
    'BNE rel',  'CMP ind,Y', '*JAM ', '*DCP ind,Y', '*NOP zpg,X', 'CMP zpg,X', 'DEC zpg,X', '*DCP zpg,X', 'CLD impl', 'CMP abs,Y', '*NOP impl', '*DCP abs,Y', '*NOP abs,X', 'CMP abs,X', 'DEC abs,X', '*DCP abs,X',
    'CPX #',    'SBC X,ind', '*NOP #', '*ISC X,ind', 'CPX zpg', 'SBC zpg', 'INC zpg', '*ISC zpg', 'INX impl', 'SBC #', 'NOP impl', '*USBC #', 'CPX abs', 'SBC abs', 'INC abs', '*ISC abs',
    'BEQ rel',  'SBC ind,Y', '*JAM ', '*ISC ind,Y', '*NOP zpg,X', 'SBC zpg,X', 'INC zpg,X', '*ISC zpg,X', 'SED impl', 'SBC abs,Y', '*NOP impl', '*ISC abs,Y', '*NOP abs,X', 'SBC abs,X', 'INC abs,X', '*ISC abs,X'
]

def pla(i):
    o = []

    def a(flag, string):
        if (flag):
            o.append(string)

    I0  = i & 1 == 1
    nI0 = i & 1 == 0
    I1  = i & 2 == 2
    nI1 = i & 2 == 0
    I2  = i & 4 == 4
    nI2 = i & 4 == 0
    I3  = i & 8 == 8
    nI3 = i & 8 == 0
    I4  = i & 16 == 16
    nI4 = i & 16 == 0
    I5  = i & 32 == 32
    nI5 = i & 32 == 0
    I6  = i & 64 == 64
    nI6 = i & 64 == 0
    I7  = i & 128 == 128
    nI7 = i & 128 == 0

    # 138 - 129
    PH_L_T = not (I0 or I1 or I2 or nI3 or I4 or I7)
    a(PH_L_T, "PH_L_T")
    implied_T = not (I0 or I2 or nI3 or PH_L_T)
    a(implied_T, "implied_T")
    CLV_T      = not( I0 or  I1 or  I2 or nI3 or nI4 or nI5 or  I6 or nI7)
    a(CLV_T, "CLV_T")
    adXY_T4 = not (nI3 or nI4)
    a(adXY_T4, "adXY_T4")
    ind_T5 = not (nI0 or I2 or I3)
    a(ind_T5, "ind_T5")
    zpd_T2 = not (nI2 or I3 or I4)
    a(zpd_T2, "zpd_T2")
    ad_T3 = not (nI2 or nI3 or I4)
    a(ad_T3, "ad_T3")
    CLD_SED_T0 = not ( I0 or  I1 or  I2 or nI3 or nI4 or        nI6 or nI7)
    a(CLD_SED_T0, "CLD_SED_T0")

    # 128 - 112
    CPXY_ZP_T1 = not ( I0 or  I1 or         I3 or  I4 or        nI6 or nI7)
    a(CPXY_ZP_T1, "CPXY_ZP_T1")
    ASL_ROL_T1 = not (       nI1 or  I2 or nI3 or  I4 or         I6 or  I7)
    a(ASL_ROL_T1, "ASL_ROL_T1")
    CPXY_AD_T1 = not ( I0 or  I1 or nI2 or nI3 or  I4 or        nI6 or nI7)
    a(CPXY_AD_T1, "CPXY_AD_T1")
    CMP_T1     = not (nI0 or                              I5 or nI6 or nI7)
    a(CMP_T1, "CMP_T1")
    ADC_SBC_T1 = not (nI0 or                             nI5 or nI6)
    a(ADC_SBC_T1, "ADC_SBC_T1")

    PLP_TX     = not ( I0 or  I1 or  I2 or nI3 or  I4 or nI5 or  I6 or  I7)
    a(PLP_TX, "PLP_TX")

    zpdXY_T3   = not (nI2 or I3 or nI4)
    a(zpdXY_T3, "zpdXY_T3")
    TA = adXY_T4 or ind_T5 or zpd_T2 or ad_T3 or zpdXY_T3
    a(TA, "TA")
    CLC_SEC_T0 = not ( I0 or  I1 or  I2 or nI3 or nI4 or         I6 or  I7)
    a(CLC_SEC_T0, "CLC_SEC_T0")
    ASL_ROL_T  = not (       nI1 or                              I6 or  I7)
    a(ASL_ROL_T, "ASL_ROL_T")
    ACR_C = CPXY_ZP_T1 or ASL_ROL_T1 or CPXY_AD_T1 or CMP_T1 or ADC_SBC_T1 or ASL_ROL_T
    a(ACR_C, "ACR_C")
    CLI_SEI    = not ( I0 or  I1 or  I2 or nI3 or nI4 or        nI6 or  I7)
    a(CLI_SEI, "CLI_SEI")

    R_DEC_INC  = not (       nI1 or                             nI6)
    a(R_DEC_INC, "LSR_ROR_DEC_INC_T")
    RMW = ASL_ROL_T or R_DEC_INC
    a(RMW, "RMW")
    SHIFT_RMW  = not (       nI1 or                                     I7)
    a(SHIFT_RMW, "SHIFT_RMW")

    # 111 - 94
    PHP_T      = not ( I0 or  I1 or  I2 or nI3 or  I4 or  I5 or  I6 or  I7)
    a(PHP_T, "PHP_T")

    STAXY_TA   = not (                                    I5 or  I6 or nI7)
    a(STAXY_TA, "STAXY_TA")

    BRK_RTI_TX = not ( I0 or  I1 or  I2 or  I3 or  I4 or  I5 or         I7)
    a(BRK_RTI_TX, "BRK_RTI_TX")

    _ADXY_T3   = not (                     nI3)
    a(_ADXY_T3, "_ADXY_T3")
    _ANDY_T4   = not (               I2 or  I3)
    a(_ANDY_T4, "_ANDY_T4")
    EOIC = _ADXY_T3 or _ANDY_T4
    a(EOIC, "EOIC")

    # 93 - 77
    RTS_T5     = not ( I0 or  I1 or  I2 or  I3 or  I4 or nI5 or nI6 or  I7)
    a(RTS_T5, "RTS_T5")
    BR_T3      = not ( I0 or  I1 or  I2 or  I3 or nI4)
    a(BR_T3, "BR_T3")
    GP1_T2     = not (nI0 or         I2 or  I3)
    a(GP1_T2, "GP1_T2")
    ZPD_XY_T2  = not (              nI2 or  I3)
    a(ZPD_XY_T2, "ZPD_XY_T2")
    STA_TA     = not (nI0 or                              I5 or  I6 or nI7)
    a(STA_TA, "STA_TA")
    ZPG = GP1_T2 or ZPD_XY_T2
    a(ZPG, "ZPG")
    LSR_ROR_TM = not (       nI1 or                             nI6 or  I7)
    a(LSR_ROR_TM, "LSR_ROR_TM")
    LSRRORA_T0 = not (       nI1 or  I2 or nI3 or  I4 or        nI6 or  I7)
    a(LSRRORA_T0, "LSR_ROR_A_T0")
    LSR = LSR_ROR_TM or LSRRORA_T0
    a(LSR, "LSR")
    PHA_T2     = not ( I0 or  I1 or  I2 or nI3 or  I4 or  I5 or nI6 or  I7)
    a(PHA_T2, "PHA_T2")

    # 76 - 58
    AND_T0     = not (nI0 or                             nI5 or  I6 or  I7)
    a(AND_T0, "AND_T0")
    BIT_T0     = not ( I0 or  I1 or nI2 or         I4 or nI5 or  I6 or  I7)
    a(BIT_T0, "BIT_T0")
    TAX_T0     = not (       nI1 or  I2 or nI3 or  I4 or nI5 or  I6 or nI7)
    a(TAX_T0, "TAX_T0")
    TAY_T0     = not ( I0 or  I1 or  I2 or nI3 or  I4 or nI5 or  I6 or nI7)
    a(TAY_T0, "TAY_T0")
    GP1_T0     = not (nI0)
    a(GP1_T0, "GP1_T0")
    LDA_T0     = not (nI0 or                             nI5 or  I6 or nI7)
    a(LDA_T0, "LDA_T0")
    PLA_T0     = not ( I0 or  I1 or  I2 or nI3 or  I4 or nI5 or nI6 or  I7)
    a(PLA_T0, "PLA_T0")
    TXA_T0     = not (       nI1 or  I2 or nI3 or  I4 or  I5 or  I6 or nI7)
    a(TXA_T0, "TXA_T0")
    ROLRORA_T1 = not (       nI1 or  I2 or nI3 or  I4 or                I7)
    a(ROLRORA_T1, "ROL_ROR_A_T1")
    AND_ORA_T1 = not (nI0 or                                            I7)
    a(AND_ORA_T1, "AND_EOR_ORA_ADC_T1")
    TYA_T0     = not ( I0 or  I1 or  I2 or nI3 or nI4 or  I5 or  I6 or nI7)
    a(TYA_T0, "TYA_T0")
    SB_A = LDA_T0 or PLA_T0 or TXA_T0 or ROLRORA_T1 or ADC_SBC_T1 or AND_ORA_T1 or TYA_T0
    a(SB_A, "SB_A")
    JSR_PHL_T2 = not ( I0 or  I1 or  I2 or         I4 or                I7)
    a(JSR_PHL_T2, "JSR_PHL_T2")
    A_R_L_R_T0 = not (       nI1 or  I2 or nI3 or  I4 or                I7)
    a(A_R_L_R_T0, "ASL_ROL_LSR_ROR_A_T0");
    SHFT = A_R_L_R_T0 or ASL_ROL_T
    a(SHFT, "SHFT")
    AC_SB = BIT_T0 or TAX_T0 or TAY_T0 or A_R_L_R_T0 or (GP1_T0 and not LDA_T0)
    a(AC_SB, "AC_SB")

    # 56 - 32
    ROL_T      = not (       nI1 or                      nI5 or  I6 or  I7)
    a(ROL_T, "ROL_T")
    ADC_SBC_T0 = not (nI0 or                             nI5 or nI6)
    a(ADC_SBC_T0, "ADC_SBC_T0")
    ASRL = ROL_T or ADC_SBC_T0
    a(ASRL, "ASRL")
    SBC_T0     = not (nI0 or                             nI5 or nI6 or nI7)
    a(SBC_T0, "SBC_T0")
    JSR_T5     = not ( I0 or  I1 or  I2 or  I3 or  I4 or nI5 or  I6 or  I7)
    a(JSR_T5, "JSR_T5")
    CMP_T0     = not (nI0 or                              I5 or nI6 or nI7)
    a(CMP_T0, "CMP_T0")
    CP_INXY_T0 = not ( I0 or  I1 or                I4 or        nI6 or nI7)
    a(CP_INXY_T0, "CP_INXY_T0")
    NOT_DB = SBC_T0 or JSR_T5 or CMP_T0 or CP_INXY_T0
    a(NOT_DB, "NOT_DB")
    INDX_T4    = not (nI0 or         I2 or  I3 or  I4)
    a(INDX_T4, "INDX_T4")
    RTS_I_T    = not ( I0 or  I1 or  I2 or  I3 or  I4 or        nI6 or  I7)
    a(RTS_I_T, "RTS_I_T")
    JMP_T3     = not ( I0 or  I1 or nI2 or nI3 or  I4 or        nI6 or  I7)
    a(JMP_T3, "JMP_T3")
    SET_C = CMP_T0 or CP_INXY_T0 or JMP_T3
    a(SET_C, "SET_C")
    ORA_T0     = not (nI0 or                              I5 or  I6 or  I7)
    a(ORA_T0, "ORA_T0")
    INC_TM     = not (       nI1 or                      nI5 or nI6 or nI7)
    a(INC_TM, "INC_TM")
    PLP_PLA    = not ( I0 or  I1 or  I2 or nI3 or  I4 or nI5 or         I7)
    a(PLP_PLA, "PLP_PLA")
    EOR_T0     = not (nI0 or                              I5 or nI6 or  I7)
    a(EOR_T0, "EOR_T0")

    # 31 - 24
    ROR_T      = not (       nI1 or                      nI5 or nI6 or  I7)
    a(ROR_T, "ROR_T")
    ADXY_T3    = not (                     nI3 or nI4)
    a(ADXY_T3, "ADXY_T3")
    INDY_T2    = not (nI0 or          I2 or I3 or nI4)
    a(INDY_T2, "INDY_T2")
    INDY_T4    = not (nI0 or          I2 or I3 or nI4)
    a(INDY_T4, "INDY_T4")
    INDX_T3    = not (nI0 or          I2 or I3 or  I4)
    a(INDX_T3, "INDX_T3")
    INC = INC_TM or PLP_PLA or ADXY_T3 or INDY_T2 or INDY_T4 or INDX_T3
    a(INC, "INC")
    RTI_T4     = not ( I0 or  I1 or  I2 or  I3 or  I4 or  I5 or nI6 or  I7)
    a(RTI_T4, "RTI_T4")
    BRK_JSR_T4 = not ( I0 or  I1 or  I2 or  I3 or  I4 or         I6 or  I7)
    a(BRK_JSR_T4, "BRK_JSR_T4")
    BRK_RTJ_T3 = not ( I0 or  I1 or  I2 or         I4 or                I7)
    a(BRK_RTJ_T3, "BRK_RTJ_T3")
    PHP_PHA    = not ( I0 or  I1 or  I2 or nI3 or  I4 or  I5 or         I7)
    a(PHP_PHA, "PHP_PHA")
    BRJP_T3    = not ( I0 or  I1 or                I4 or nI5 or         I7)
    a(BRJP_T3, "BRJP_T3")
    BRJP_T2    = not ( I0 or  I1 or  I2 or         I4 or                I7)
    a(BRJP_T2, "BRJP_T2")

    # 23 - 9
    LDY_T0     = not ( I0 or  I1 or                I4 or nI5 or  I6 or nI7)
    a(LDY_T0, "LDY_T0")
    LDY2_T0    = not ( I0 or  I1 or nI2 or               nI5 or  I6 or nI7)
    a(LDY2_T0, "LDY2_T0")
    INY_DEY_T1 = not ( I0 or  I1 or  I2 or nI3 or  I4 or  I5        or nI7)
    a(INY_DEY_T1, "INY_DEY_T1")
    SB_Y = LDY_T0 or LDY2_T0 or INY_DEY_T1;
    a(SB_Y, "SB_Y")
    TSX_T0     = not (       nI1 or  I2 or nI3 or nI4 or nI5 or  I6 or nI7)
    a(TSX_T0, "TSX_T0")
    S_SB = TSX_T0;
    a(S_SB, "S_SB")
    INX_T1     = not ( I0 or  I1 or  I2 or nI3 or  I4 or nI5 or nI6 or nI7)
    a(INX_T1, "INX_T1")
    DEX_T1     = not (       nI1 or  I2 or nI3 or  I4 or  I5 or nI6 or nI7)
    a(DEX_T1, "DEX_T1")
    LDX_T0     = not (       nI1 or                      nI5 or  I6 or nI7)
    a(LDX_T0, "LDX_T0")
    SB_X = TSX_T0 or INX_T1 or DEX_T1 or LDX_T0;
    a(SB_X, "SB_X")
    TXS_T0     = not (       nI1 or  I2 or nI3 or nI4 or  I5 or  I6 or nI7)
    a(TXS_T0, "TXS_T0")
    TXS = TXS_T0;
    a(TXS, "TXS")
    STX_TA     = not (       nI1 or                       I5 or  I6 or nI7)
    a(STX_TA, "STX_TA")
    CPX_INX_T0 = not ( I0 or  I1 or                I4 or nI5 or nI6 or nI7)
    a(CPX_INX_T0, "CPX_INX_T0")
    DEX_T0     = not (       nI1 or  I2 or nI3 or  I4 or  I5 or nI6 or nI7)
    a(DEX_T0, "DEX_T0")
#    TXA_T0     = not (       nI1 or  I2 or nI3 or  I4 or  I5 or  I6 or nI7)
#    a(TXA_T0, "TXA_T0")
    INDX_T2    = not (nI0 or         I2 or  I3 or  I4)
    a(INDX_T2, "INDX_T2")
    ANYX_T2    = not (              nI2 or        nI4)
    a(ANYX_T2, "ANYX_T2")
    LDX_STX    = not (       nI1 or                              I6 or nI7)
    a(LDX_STX, "LDX_STX")
    X_SB = TXS_T0 or STX_TA or CPX_INX_T0 or DEX_T0 or TXA_T0 or INDX_T2 or (ANYX_T2 and not LDX_STX)
    a(X_SB, "X_SB")

    # 7 - 2
    CPY_INY_T0 = not ( I0 or  I1 or                I4 or  I5 or nI6 or nI7)
    a(CPY_INY_T0, "CPY_INY_T0")
#    TYA_T0     = not ( I0 or  I1 or  I2 or nI3 or nI4 or  I5 or  I6 or nI7)
#    a(TYA_T0, "TYA_T0")
    INY_DEY_T0 = not ( I0 or  I1 or  I2 or nI3 or  I4 or  I5 or        nI7)
    a(INY_DEY_T0, "INY_DEY_T0")
    ADY_T2     = not (nI0 or         I2 or nI3 or nI4)
    a(ADY_T2, "ADY_T2")
    INDY_T3    = not (nI0 or         I2 or  I3 or nI4)
    a(INDY_T3, "INDY_T3")
    STY_TA     = not ( I0 or  I1 or nI2 or                I5 or  I6 or nI7)
    a(STY_TA, "STY_TA")
    Y_SB = CPY_INY_T0 or TYA_T0 or INY_DEY_T0 or ADY_T2 or INDY_T3 or STY_TA or (ANYX_T2 and LDX_STX)
    a(Y_SB, "Y_SB")
    ST_XY = STX_TA or STY_TA
    a(ST_XY, "ST_XY")

    PC0 = i & 0x92
    a(PC0, "PC0")
    PC1 = i & 0x0D == 8
    a(PC1, "PC1")
    PC01 = PC0 and PC1
    a(PC01, "PC01")
    PC2 = i & 0x1D == 9
    a(PC2, "PC2")
    PC3 = i & 0x9D == 0x80
    a(PC3, "PC3")
    PC2C = PC3 or PC2 or PC01
    a(PC2C, "PC2C")

    return o

for i in range(256):
    print("{0:2X}: {1:10s} {2}".format(i, OPCODE_MAP[i], pla(i)))
