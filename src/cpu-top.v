`timescale 1ns / 1ps
`default_nettype none


module UM6507_TOP(
    output wire RW,
    output wire [15:0] ADDRESS,
    output wire [7:0] DB_OUT,
    input  wire [7:0] DB_IN,
    input  wire RDY, CLK, RST

    , output wire [15:0] PC_DBG
    , output wire [7:0] S_OUT_DBG, X_OUT_DBG, Y_OUT_DBG, A_OUT_DBG, P_DBG
    , output wire [7:0] SB_BUS_DBG, ADL_BUS_DBG, ADH_BUS_DBG
    , output wire [7:0] ALU_OUT_DBG //, DAA_OUT_DBG
    , output wire [5:0] T_DBG
    , output wire INC_PC_DBG, SB_DB_DBG
    , output wire ADL_ADD_DBG, ADD_ADL_DBG
//    , output wire BTKN_DBG, nBFW_DBG
//    , output wire S_SB_DBG, SB_S_DBG, S_ADL_DBG
//    , output wire SB_Y_DBG, SB_X_DBG, Y_SB_DBG, X_SB_DBG
//    , output wire TA_DBG, TM_DBG, TW_DBG, RMW_DBG
    , output wire C_IN_DBG, C_OUT_DBG, PXC_DBG //, HC_OUT_DBG, DAA_DBG, DSA_DBG
//    , output wire ZERO_ADD_DBG
);

    wire [7:0] DB_BUS, SB_BUS, ADH_BUS, ADL_BUS;

    assign DB_OUT = DB_BUS;

    wire [5:0] T;
    wire TM, TW, TW_DELAY, nTA, RMW, nWR, LAST_CYCLE;
    UM6507_STATES t(T, TM, TW, TW_DELAY, RW, nTA, RMW, nWR, T1S, LAST_CYCLE, CLK, RST);

    wire [7:0] IR;
    UM6507_REGISTER ir(IR, DB_IN, T[1], CLK);

    wire nBFW, BTKN, T1S;
    BRANCH_CONTROL bc(nBFW, BTKN, T1S, T, DB_IN, IR, P_OUT, C_OUT, BR, CLK);

    wire PRE_2CYCLES, STACK, IMPL, CLV, IR5_D, AVR_V, CMP, DB_PS, BIT_T0, BIT_T1, IR5_C, ACR_C;
    wire EOI, JMP, JRB, ADXY_T3, EOIC, RTS_T5, WREA, BR, ADXY2, PCH, ZPG, LSR, SHFT, ADC_SBC, SBC, ASRL, NOT_DB;
    wire SET_C, INC, NO_ABH, NO_ADL, STKOP, TXS, PGX, PGCR, AND, OR, ADD_0, DLDB, XOR, STXY;
    UM6507_PLA pla(
        PRE_2CYCLES,
        STACK, IMPL, CLV, IR5_D,
        AVR_V, CMP, DB_PS, BIT_T0, BIT_T1, nTA, IR5_C, ACR_C, RMW,
        EOI, P_DB, nWR, JMP, JRB, ADXY_T3, EOIC,
        RTS_T5, WREA, BR, ADXY2, PCH, ZPG, LSR, AC_DB,
        PGX, PGCR, AND, SB_AC, S_ADL, SHFT, AC_SB,
        ADC_SBC, SBC, ASRL, NOT_DB, SET_C, OR, ADD_0, DLDB, XOR,
        INC, NO_ABH, ADL_ADD, NO_ADL, STKOP,
        SB_Y, S_SB, SB_X, TXS, X_SB,
        Y_SB, STXY,
        IR, DB_IN, T, TM, TW, TW_DELAY);

    wire [7:0] PCL_OUT, PCH_OUT;
    wire ADL_PCL, ADH_PCH, INC_PC;
    UM6507_PROGRAM_COUNTER pc(PCL_OUT, PCH_OUT, ADL_BUS, ADH_BUS, ADL_PCL, ADH_PCH, INC_PC, CLK, RST);

    wire ADH_ABH, ADL_ABL, PCH_ADH;
    UM6507_REGISTER abh(ADDRESS[15:8], ADH_BUS, ADH_ABH, CLK);
    UM6507_REGISTER abl(ADDRESS[7:0], ADL_BUS, ADL_ABL, CLK);

    wire [7:0] ALU_OUT;
    wire DAA, DSA, V_OUT, HC_OUT, C_OUT, PXC, nDB_ADD, ADL_ADD, ZERO_ADD, C_IN;
    UM6507_ALU alu(ALU_OUT, V_OUT, HC_OUT, C_OUT, PXC, DB_BUS, ADL_BUS, SB_BUS, nDB_ADD, ADL_ADD, ZERO_ADD, AND, OR, XOR,
        LSR, C_IN, DAA, CLK);

    wire [7:0] DAA_OUT;
    UM6507_DECIMAL_ADJUST_ADDER daa(DAA_OUT, SB_BUS, DAA, DSA, C_OUT, HC_OUT);

    wire SB_S, SB_X, SB_Y, SB_AC;
    wire [7:0] S_OUT, X_OUT, Y_OUT, A_OUT;
    UM6507_REGISTER rS(S_OUT, SB_BUS, SB_S, CLK);
    UM6507_REGISTER rX(X_OUT, SB_BUS, SB_X, CLK);
    UM6507_REGISTER rY(Y_OUT, SB_BUS, SB_Y, CLK);
    UM6507_REGISTER rA(A_OUT, DAA_OUT, SB_AC, CLK);

    wire S_SB, X_SB, Y_SB, ADD_SB, AC_SB;
    UM6507_SB_MUXER sbMux(SB_BUS, DB_IN, PCH_OUT, A_OUT, S_OUT, X_OUT, Y_OUT, ALU_OUT, DL_DB, SB_DB, PCH_ADH, SB_ADH,
        S_SB, X_SB, Y_SB, ADD_SB, AC_SB);

    wire [7:0] P_OUT;
    wire DL_DB, SB_DB, PCL_DB, PCH_DB, P_DB, AC_DB;
    UM6507_DB_MUXER dbMux(DB_BUS, DB_IN, PCL_OUT, PCH_OUT, SB_BUS, P_OUT, A_OUT, DL_DB, PCL_DB, PCH_DB, SB_DB, P_DB,
        AC_DB);

    wire DL_ADL, S_ADL, ADD_ADL;
    UM6507_ADL_MUXER adlMux(ADL_BUS, DB_IN, PCL_OUT, S_OUT, ALU_OUT, DL_ADL, S_ADL, ADD_ADL, RST);

    wire DL_ADH, SB_ADH, ZERO_ADH, ONE_ADH;
    UM6507_ADH_MUXER adhMux(ADH_BUS, DB_IN, PCH_OUT, SB_BUS, DL_ADH, SB_ADH, PCH_ADH, ZERO_ADH, ONE_ADH, RST);

    wire DB7_N, DB6_V, DB_ZDI, DBZ_Z, DB0_C;
    UM6507_FLAGS flags(P_OUT, DB_BUS, CLV, AVR_V, ACR_C, IR5_D, IR5_C, V_OUT, C_OUT, IR[5], DB7_N, DB6_V, DB_ZDI,
        DBZ_Z, DB0_C, CLK);

////////////////////

    // SB_DB: (25 shft!) | (3 stXY!) | (16 jsr2!) | (!AND & (TW | (28 sbA!) | (7 sbY!) | (5 sbX!))) [COMPLETE]
    // DL_DB: TM | !(IMPL | !(T0 | (40 adxy2))) | (43 dldb) [COMPLETE]
    // nDB_ADD: (20 notdb!) | !(bfw | !BR3) [COMPLETE]
    // C_IN: (12 inc) | (11 adlB!) | (19 ret) | (18 setC!) | !(bfw | !BR3) |
    //      ((24 asrl!) & FLAG_C & (T0 | TM)) [COMPLETE]
    // DB6_V: (58 dbPS!) | (57 bit0) [COMPLETE]
    // DB_ZDI: (58 dbPS!) [COMPLETE]
    // DB0_C: (58 dbPS!) | (35 lsr) [COMPLETE]

    // Timer reset: ((45 eoic!) & !pcx & !((49 stAXY) & !RMW)) | (TW | (51 eoi) | ( 41 br3))
    //(!RDY) | (45 eoic!) | (pxc*) | ((49 stAXY) & !RMW) | (T1S) | TW | (51 eoi) | (41 br3) |
    //              (!RMW & TA & (47 jmpex!)

    // DBZ_Z: !((54 bit1) | (59 acr/C) | )
    //      AND | TW | (28 sbA!) | (7 sbY!) | (5 sbX!)
    // DB7_N: !(54 bit1) & (!DBZ_Z | (58 dbPS!))
    // ADL_PCL: (42 rts5) | (PCL_ADL) | T0 | (41 br3) [COMPLETE]
    // ADD_ADL = (32 pgx) & (27 noadl!) [COMPLETE]


    assign ADL_ABL = !(TM | TW | PGCR);
    assign ADH_ABH = !(TM | TW | NO_ABH | (!PXC & PGX & !BR));
    assign DL_DB = RW & (TW | !((IMPL & !STACK) | !(T[0] | ADXY2)) | DLDB);
    assign SB_DB = SHFT | STXY | CMP | (!AND & (SB_AC | SB_Y | SB_X | BIT_T1 | TW_DELAY)) | (BR & T[2]);
    assign nDB_ADD = NOT_DB | (BR & T[3] & !nBFW);
    assign LAST_CYCLE = PRE_2CYCLES | EOI | (EOIC & !C_OUT) | (BR & T[3] & !T1S) | (!nTA & !RMW & !JMP) | TW;
    assign INC_PC = !RST & (T[1] | (T[2] & !IMPL) | ADXY_T3);
    assign C_IN = INC | SET_C | (ASRL & P_OUT[0] & (T[0] | TW)) | (BR & T[3] & !nBFW);
    assign ADD_SB = T[1] | STKOP | TW_DELAY | PGX;    // JSR_T5
    assign SB_S = TXS | STKOP;  // [INCOMPLETE]
    assign DB7_N = ACR_C | SB_AC | SB_X | SB_Y | BIT_T0 | DB_PS | TW_DELAY;
    assign DBZ_Z = ACR_C | SB_AC | SB_X | SB_Y | BIT_T1 | TW_DELAY;
    assign DB6_V = BIT_T0 | DB_PS;
    assign DB_ZDI = DB_PS;
    assign DB0_C = DB_PS;    // Could use DB_ZDI
    assign DAA = P_OUT[3] & ADC_SBC & !SBC;
    assign DSA = P_OUT[3] & SBC;
    assign DL_ADL = ZPG;
    assign DL_ADH = WREA | JRB;
    assign ZERO_ADH = ZPG;
    assign ONE_ADH = S_ADL;
    assign ZERO_ADD = INC | ADD_0;
    assign ADD_ADL = NO_ADL; // [INCOMPLETE]
    assign SB_ADH = (BR & T[3]) | PGX;
    assign PCH_ADH = BR & T[3];
    assign ADL_PCL = T[0] | (BR & T[3]); // INCOMPLETE
    assign ADH_PCH = T[0] | PCH; // INCOMPLETE

    assign PCL_DB = 0, PCH_DB = 0;

    ////////////// DEBUG ///////////////

    assign PC_DBG = { PCH_OUT, PCL_OUT };
    assign S_OUT_DBG = S_OUT, X_OUT_DBG = X_OUT, Y_OUT_DBG = Y_OUT, A_OUT_DBG = A_OUT, P_DBG = P_OUT;
    assign SB_BUS_DBG = SB_BUS, ADH_BUS_DBG = ADH_BUS, ADL_BUS_DBG = ADL_BUS;
    assign ALU_OUT_DBG = ALU_OUT; //, DAA_OUT_DBG = DAA_OUT;
    assign T_DBG = T;
    assign INC_PC_DBG = INC_PC, SB_DB_DBG = SB_DB;
    assign ADL_ADD_DBG = ADL_ADD, ADD_ADL_DBG = ADD_ADL;
//    assign BTKN_DBG = BTKN, nBFW_DBG = nBFW;
//    assign S_SB_DBG = S_SB, SB_S_DBG = SB_S, S_ADL_DBG = S_ADL;
//    assign SB_Y_DBG = SB_Y, SB_X_DBG = SB_X, Y_SB_DBG = Y_SB, X_SB_DBG = X_SB;
//    assign TA_DBG = TA, TM_DBG = TM, TW_DBG = TW, RMW_DBG = RMW;
    assign C_IN_DBG = C_IN, C_OUT_DBG = C_OUT, PXC_DBG = PXC; //, HC_OUT_DBG = HC_OUT, DAA_DBG = DAA, DSA_DBG = DSA;
//    assign ZERO_ADD_DBG = ZERO_ADD;

endmodule


module UM6507_REGISTER(
    output reg  [7:0] DOUT = 0,
    input  wire [7:0] DIN,
    input  wire LOAD, CLK
);

    always @ (negedge CLK)
        if (LOAD)
            DOUT <= DIN;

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
    output reg  TM = 0, TW = 0, TW_DELAY = 0, RW = 1,
    input  wire nTA, RMW, nWR, T1S, LAST_CYCLE, CLK, RST
);

    always @ (negedge CLK)
        if (RST)
            T <= 6'b000010;
        else begin
            T[5:3] <= LAST_CYCLE | T1S | T[0] ? 3'b000 : T[4:2];
            T[2] <= T[1];
            T[1] <= T[0] | T1S;
            T[0] <= LAST_CYCLE;
        end

    always @ (negedge CLK)
        if (RST) begin
            RW <= 1;
            TM <= 0;
            TW <= 0;
            TW_DELAY <= 0;
        end else begin
            RW <= nWR;
            TM <= RMW & !nTA;
            TW <= TM;
            TW_DELAY <= TW;
        end

endmodule


module UM6507_PROGRAM_COUNTER(
    output wire [7:0] PCL, PCH,
    input  wire [7:0] ADL, ADH,
    input  wire ADL_PCL, ADH_PCH, INC, CLK, RST
);

    reg [15:0] PC = 0;
    wire [15:0] INC_PC = PC + 1;

    assign PCL = INC ? INC_PC[7:0] : PC[7:0];
    assign PCH = INC ? INC_PC[15:8] : PC[15:8];

    always @ (negedge CLK) begin
        if (INC)
            PC <= INC_PC;
        if (ADL_PCL | RST)
            PC[7:0] <= ADL;
        if (ADH_PCH | RST)
            PC[15:8] <= ADH;
    end

endmodule


module UM6507_ALU(
    output reg  [7:0] OUT = 0,
    output reg  V_OUT = 0, HC_OUT = 0, C_OUT = 0, PXC = 0,
    input  wire [7:0] DB_BUS, ADL_BUS, SB_BUS,
    input  wire nDB_ADD, ADL_ADD, ZERO_ADD,
    input  wire AND, OR, XOR, LSR, C_IN, DAA, CLK
);

    wire [7:0] A_IN = ZERO_ADD ? 0 : SB_BUS;
    wire [7:0] B_IN = nDB_ADD ? ~DB_BUS : ADL_ADD ? ADL_BUS : DB_BUS;

    wire [4:0] LOW_SUM = A_IN[3:0] + B_IN[3:0] + C_IN;
    wire HC = LOW_SUM[4] | (DAA && LOW_SUM >= 10);
    wire [4:0] HIGH_SUM = A_IN[7:4] + B_IN[7:4] + HC;

    always @ (negedge CLK) begin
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
    input  wire CLV, AVR_V, ACR_C, IR5_D, IR5_C, AVR, ACR, IR5, DB7_N, DB6_V, DB_ZDI, DBZ_Z, DB0_C, CLK
);

    reg N = 0, V = 0, D = 0, Z = 0, C = 0;

    assign OUT = { N, V, 2'b11, D, 1'b1, Z, C };

    always @ (negedge CLK) begin
        if (DB7_N)
            N <= DB_BUS[7];
        if (CLV | AVR_V | DB6_V)
            V <= ~(CLV | (AVR_V & !AVR) | (DB6_V & !DB_BUS[6]));
        if (IR5_D | DB_ZDI)
            D <= ~((IR5_D & !IR5) | (DB_ZDI & !DB_BUS[3]));
        if (DBZ_Z | DB_ZDI)
            Z <= ~((DBZ_Z & (DB_BUS != 8'h00)) | (DB_ZDI & !DB_BUS[1]));
        if (IR5_C | ACR_C | DB0_C)
            C <= ~((IR5_C & !IR5) | (ACR_C & !ACR) | (DB0_C & !DB_BUS[0]));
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
