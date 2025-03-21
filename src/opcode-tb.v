`timescale 1ns / 1ps
`default_nettype none


`define SAVE_CURRENT_STATE() \
    LAST_ADDR = ADDRESS; LAST_A = A_OUT; LAST_X = X_OUT; LAST_Y = Y_OUT; LAST_S = S_OUT; LAST_P = P_OUT;

`define TEST(ADDR, A, X, Y, S, P) \
    if ((ADDR) != ADDRESS || (A) != A_OUT || (X) != X_OUT || (Y) != Y_OUT || (S) != S_OUT || (P) != P_OUT) \
        $display("### EXPECTED PC:%4X A:%X X:%X Y:%X S:%X P:%X RESULT PC:%X A:%X X:%X Y:%X S:%X P:%X LINE %1d", \
            ADDR, A, X, Y, S, P, ADDRESS, A_OUT, X_OUT, Y_OUT, S_OUT, P_OUT, `__LINE__);

`define TEST_ADDRESS(ADDR) \
    if ((ADDR) != ADDRESS || !RW) \
        $display("### EXPECTED PC:%4X RW:1 RESULT PC:%4X RW:%b LINE %ld", ADDR, ADDRESS, RW, `__LINE__);

`define TEST_STORE(ADDR, VALUE) \
    if ((ADDR) != ADDRESS || (VALUE) != DB_OUT || RW) \
        $display("### EXPECTED PC:%4X DB_OUT:%2X RW:0 RESULT PC:%4X DB_OUT:%2X RW:%b LINE %ld", ADDR, VALUE, ADDRESS, DB_OUT, RW, `__LINE__);

`define _TEST_ADC_IMM(C, A, I, R, F) \
    DB = (C) ? 8'h38 : 8'h18; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;  /* SEC/CLC */ \
    DB = 8'hA9; CLK = 1; #5; CLK = 0; #5; DB = A; CLK = 1; #5; CLK = 0; #5; /* LDA # */ \
    DB = 8'h69; CLK = 1; #5; CLK = 0; #5; `SAVE_CURRENT_STATE DB = I; CLK = 1; #5; CLK = 0; #5;  /* ADC # */ \
    DB = 8'hEA; CLK = 1; #5; CLK = 0; #5; \
    `TEST(LAST_ADDR + 2, R, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3C) | (F)) CLK = 1; #5; CLK = 0; #5;   // NOP

`define _TEST_ADC_ZPG(C, A, L, I, R, F) \
    DB = (C) ? 8'h38 : 8'h18; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;  /* SEC/CLC */ \
    DB = 8'hA9; CLK = 1; #5; CLK = 0; #5; DB = A; CLK = 1; #5; CLK = 0; #5; /* LDA # */ \
    DB = 8'h65; CLK = 1; #5; CLK = 0; #5; `SAVE_CURRENT_STATE  DB = L; CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({8'h00, L}); DB = I; CLK = 1; #5; CLK = 0; #5;  /* ADC zpg */ \
    DB = 8'hEA; CLK = 1; #5; CLK = 0; #5; \
    `TEST(LAST_ADDR + 2, R, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3C) | (F)) CLK = 1; #5; CLK = 0; #5;   // NOP

`define _TEST_SBC_IMM(C, A, I, R, F) \
    DB = (C) ? 8'h38 : 8'h18; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;  /* SEC/CLC */ \
    DB = 8'hA9; CLK = 1; #5; CLK = 0; #5; DB = A; CLK = 1; #5; CLK = 0; #5; /* LDA # */ \
    DB = 8'hE9; CLK = 1; #5; CLK = 0; #5; `SAVE_CURRENT_STATE DB = I; CLK = 1; #5; CLK = 0; #5;  /* SBC # */ \
    DB = 8'hEA; CLK = 1; #5; CLK = 0; #5; \
    `TEST(LAST_ADDR + 2, R, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3C) | (F)) CLK = 1; #5; CLK = 0; #5;   // NOP

`define _TEST_SBC_ZPG(C, A, L, I, R, F) \
    DB = (C) ? 8'h38 : 8'h18; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;  /* SEC/CLC */ \
    DB = 8'hA9; CLK = 1; #5; CLK = 0; #5; DB = A; CLK = 1; #5; CLK = 0; #5; /* LDA # */ \
    DB = 8'hE5; CLK = 1; #5; CLK = 0; #5; `SAVE_CURRENT_STATE DB = L; CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({8'h00, L}); DB = I; CLK = 1; #5; CLK = 0; #5;  /* SBC # */ \
    DB = 8'hEA; CLK = 1; #5; CLK = 0; #5; \
    `TEST(LAST_ADDR + 2, R, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3C) | (F)) CLK = 1; #5; CLK = 0; #5;   // NOP


module OPCODE_tb();
    reg  RST, CLK;
    wire RW;
    wire [15:0] ADDRESS, PC;
    reg  [15:0] LAST_ADDR = 0;
    reg  [7:0] DB = 0, LAST_A = 0, LAST_X = 0, LAST_Y = 0, LAST_S = 0, LAST_P = 0;
    wire [7:0] DB_OUT, S_OUT, X_OUT, Y_OUT, A_OUT, P_OUT;

    UM6507_TOP cpu(RW, ADDRESS, DB_OUT, DB, 1, CLK, RST, PC, S_OUT, X_OUT, Y_OUT, A_OUT, P_OUT);

    task RESET();
        begin
            RST = 1; CLK = 0; #5; RST = 0; #5;
        end
    endtask

    task TEST_CLC_SEC();
        begin
            RESET();
            $display("CLC/SEC [18/38]");

            `SAVE_CURRENT_STATE
            DB = 8'h18; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLC
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hFE)            // c

            `SAVE_CURRENT_STATE
            DB = 8'h38; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // SEC
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'hFE) | 8'h01)  // C

            `SAVE_CURRENT_STATE
            DB = 8'h18; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLC
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hFE)            // c
        end
    endtask

    task TEST_CLD_SED();
        begin
            RESET();
            $display("CLD/SED [D8/F8]");

            `SAVE_CURRENT_STATE
            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLD
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hF7)            // d

            `SAVE_CURRENT_STATE
            DB = 8'hF8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // SED
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'hF7) | 8'h08)  // D

            `SAVE_CURRENT_STATE
            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLD
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hF7)            // d
        end
    endtask

    task TEST_LDx_IMM();
        begin
            RESET();
            $display("LDA # [A9]");

            `SAVE_CURRENT_STATE
            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // LDA #55
            `TEST(LAST_ADDR + 2, 8'h55, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hCD; CLK = 1; #5; CLK = 0; #5;   // LDA #CD
            `TEST(LAST_ADDR + 2, 8'hCD, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDA #00
            `TEST(LAST_ADDR + 2, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            $display("LDX # [A2]");

            `SAVE_CURRENT_STATE
            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h3D; CLK = 1; #5; CLK = 0; #5;   // LDX #3D
            `TEST(LAST_ADDR + 2, LAST_A, 8'h3D, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5;   // LDX #A8
            `TEST(LAST_ADDR + 2, LAST_A, 8'hA8, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDX #00
            `TEST(LAST_ADDR + 2, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            $display("LDY # [A0]");

            `SAVE_CURRENT_STATE
            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h61; CLK = 1; #5; CLK = 0; #5;   // LDY #61
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, 8'h61, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5;   // LDY #BA
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, 8'hBA, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDY #00
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, 8'h00, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
        end
    endtask

    task TEST_Txx();
        begin
            RESET();
            $display("TAX/TAY [AA/A8]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // LDA #55

            `SAVE_CURRENT_STATE
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h55, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h55, LAST_S, LAST_P & 8'h7D)             // nz

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hCD; CLK = 1; #5; CLK = 0; #5;   // LDA #CD

            `SAVE_CURRENT_STATE
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAX
            `TEST(LAST_ADDR + 1, LAST_A, 8'hCD, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'hCD, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDA #00

            `SAVE_CURRENT_STATE
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            `SAVE_CURRENT_STATE
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h00, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            $display("TXA/TXS [8A/9A]");

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h3D; CLK = 1; #5; CLK = 0; #5;   // LDX #3D

            `SAVE_CURRENT_STATE
            DB = 8'h8A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXA
            `TEST(LAST_ADDR + 1, 8'h3D, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXS
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, 8'h3D, LAST_P)                     // ---

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5;   // LDX #A8

            `SAVE_CURRENT_STATE
            DB = 8'h8A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXA
            `TEST(LAST_ADDR + 1, 8'hA8, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXS
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, 8'hA8, LAST_P)                     // ---

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDX #00

            `SAVE_CURRENT_STATE
            DB = 8'h8A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAX
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            `SAVE_CURRENT_STATE
            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, 8'h00, LAST_P)                     // ---

            $display("TYA [98]");

            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h61; CLK = 1; #5; CLK = 0; #5;   // LDY #61

            `SAVE_CURRENT_STATE
            DB = 8'h98; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXA
            `TEST(LAST_ADDR + 1, 8'h61, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5;   // LDY #BA

            `SAVE_CURRENT_STATE
            DB = 8'h98; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXA
            `TEST(LAST_ADDR + 1, 8'hBA, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDY #00

            `SAVE_CURRENT_STATE
            DB = 8'h98; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TAX
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            $display("TSX [BA]");

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h3D; CLK = 1; #5; CLK = 0; #5;   // LDX #3D

            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXS

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDX #00

            `SAVE_CURRENT_STATE
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TSX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h3D, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5;   // LDX #A8

            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXS

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDX #00

            `SAVE_CURRENT_STATE
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TSX
            `TEST(LAST_ADDR + 1, LAST_A, 8'hA8, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDX #00

            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TXS

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5;   // LDX #A8

            `SAVE_CURRENT_STATE
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // TSX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
        end
    endtask

    task TEST_INx();
        begin
            RESET();
            $display("INX [E8]");

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hFE; CLK = 1; #5; CLK = 0; #5;   // LDX #FE

            DB = 8'hE8; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // INX

            DB = 8'hE8; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, 8'hFF, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // INX

            DB = 8'hE8; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // INX

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, 8'h01, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            CLK = 1; #5; CLK = 0; #5;               // NOP

            $display("INY [C8]");

            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hFE; CLK = 1; #5; CLK = 0; #5;   // LDY #FE

            DB = 8'hC8; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // INY

            DB = 8'hC8; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'hFF, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // INY

            DB = 8'hC8; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h00, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // INY

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h01, LAST_S, LAST_P & 8'h7D)             // nz
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_DEx();
        begin
            RESET();
            $display("DEX [CA]");

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h02; CLK = 1; #5; CLK = 0; #5;   // LDX #02

            DB = 8'hCA; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // DEX

            DB = 8'hCA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, 8'h01, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // DEX

            DB = 8'hCA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // DEX

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, 8'hFF, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            CLK = 1; #5; CLK = 0; #5;               // NOP

            $display("DEY [88]");

            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h02; CLK = 1; #5; CLK = 0; #5;   // LDY #02

            DB = 8'h88; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // DEY

            DB = 8'h88; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h01, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // DEY

            DB = 8'h88; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h00, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // DEY

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'hFF, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_ORA_IMM();
        begin
            RESET();
            $display("ORA # [09]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDA #00

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h82; CLK = 1; #5; CLK = 0; #5;   // LDX #82                              // Nz

            DB = 8'h09; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // ORA #00

            DB = 8'h09; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // ORA #55

            DB = 8'h09; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h55, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            DB = 8'h82; CLK = 1; #5; CLK = 0; #5;   // ORA #82

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'hD7, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_AND_IMM();
        begin
            RESET();
            $display("AND # [29]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hFF; CLK = 1; #5; CLK = 0; #5;   // LDA #FF

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDX #00                              // nZ

            DB = 8'h29; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'hFF; CLK = 1; #5; CLK = 0; #5;   // AND #FF

            DB = 8'h29; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'hFF, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            `SAVE_CURRENT_STATE
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // AND #55

            DB = 8'h29; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h55, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;   // AND #AA

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_EOR_IMM();
        begin
            RESET();
            $display("EOR # [49]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDA #00

            DB = 8'h49; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;   // EOR #AA

            DB = 8'h49; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'hAA, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            `SAVE_CURRENT_STATE
            DB = 8'hFF; CLK = 1; #5; CLK = 0; #5;   // EOR #FF

            DB = 8'h49; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h55, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // EOR #55

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_ASL_A();
        begin
            RESET();
            $display("ASL A [0A]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h50; CLK = 1; #5; CLK = 0; #5;   // LDA #50

            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ASL A

            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'hA0, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ASL A

            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h40, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)   // nzC
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ASL A

            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h80, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ASL A

            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)   // nZC
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ASL A

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h02)   // nZc
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_ROL_A();
        begin
            RESET();
            $display("ROL A [2A]");

            DB = 8'h18; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLC

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h40; CLK = 1; #5; CLK = 0; #5;   // LDA #40

            DB = 8'h2A; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ROL A

            DB = 8'h2A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h80, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ROL A

            DB = 8'h2A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)   // nZC
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ROL A

            DB = 8'h2A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h01, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7C)             // nzc
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ROL A

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h02, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7C)             // nzc
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_LSR_A();
        begin
            RESET();
            $display("LSR A [4A]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;   // LDA #0A

            DB = 8'h4A; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // LSR A

            DB = 8'h4A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h05, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7C)             // nzc
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // LSR A

            DB = 8'h4A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h02, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)   // nzC
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // LSR A

            DB = 8'h4A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h01, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7C)             // nzc
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // LSR A

            DB = 8'h4A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)   // nZC
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // LSR A

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h02)   // nZc
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_ROR_A();
        begin
            RESET();
            $display("ROR A [6A]");

            DB = 8'h18; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLC

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h02; CLK = 1; #5; CLK = 0; #5;   // LDA #02

            DB = 8'h6A; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ROR A

            DB = 8'h6A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h01, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7C)             // nzc
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ROR A

            DB = 8'h6A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)   // nZC
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ROR A

            DB = 8'h6A; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h80, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // ROR A

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 1, 8'h40, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7C)             // nzc
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_CMPx_IMM(input [7:0] LOAD, CMP, input [32 * 8 - 1:0] MESSAGE);
        begin
            RESET();
            $display("%0s", MESSAGE);

            DB = LOAD; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h42; CLK = 1; #5; CLK = 0; #5;   // LDx #42

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'h62; CLK = 1; #5; CLK = 0; #5;   // CMP #62

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc
            `SAVE_CURRENT_STATE
            DB = 8'hC4; CLK = 1; #5; CLK = 0; #5;   // CMP #C4

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7C)            // nzc
            `SAVE_CURRENT_STATE
            DB = 8'h42; CLK = 1; #5; CLK = 0; #5;   // CMP #42

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)  // nZC
            `SAVE_CURRENT_STATE
            DB = 8'h24; CLK = 1; #5; CLK = 0; #5;   // CMP #24

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)  // nzC
            CLK = 1; #5; CLK = 0; #5;               // NOP

            DB = LOAD; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;   // LDx #D8

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'hE5; CLK = 1; #5; CLK = 0; #5;   // CMP #E5

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc
            `SAVE_CURRENT_STATE
            DB = 8'h93; CLK = 1; #5; CLK = 0; #5;   // CMP #93

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)   // nzC
            `SAVE_CURRENT_STATE
            DB = 8'h39; CLK = 1; #5; CLK = 0; #5;   // CMP #39

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h81)   // NzC
            `SAVE_CURRENT_STATE
            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;   // CMP #D8

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)  // nZC
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_ADC_IMM();
        begin
            RESET();
            $display("ADC # [69]");

            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLD

            `_TEST_ADC_IMM(0, 8'h22, 8'h4A, 8'h6C, 8'h00);
            `_TEST_ADC_IMM(0, 8'h6C, 8'h46, 8'hB2, 8'hC0);
            `_TEST_ADC_IMM(0, 8'hB2, 8'hF0, 8'hA2, 8'h81);
            `_TEST_ADC_IMM(1, 8'hA2, 8'h88, 8'h2B, 8'h41);
            `_TEST_ADC_IMM(1, 8'h2B, 8'hD4, 8'h00, 8'h03);
            `_TEST_ADC_IMM(1, 8'h00, 8'h42, 8'h43, 8'h00);
        end
    endtask

    task TEST_D_ADC_IMM();
        begin
            RESET();
            $display("ADC # [69] (decimal)");

            DB = 8'hF8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // SED

            `_TEST_ADC_IMM(0, 8'h22, 8'h33, 8'h55, 8'h00)   // nzcv
            `_TEST_ADC_IMM(1, 8'h22, 8'h33, 8'h56, 8'h00)   // nzcv
            `_TEST_ADC_IMM(0, 8'h08, 8'h04, 8'h12, 8'h00)   // nzcv
            `_TEST_ADC_IMM(0, 8'h09, 8'h09, 8'h18, 8'h00)   // nzcv
            `_TEST_ADC_IMM(0, 8'h64, 8'h22, 8'h86, 8'hC0)   // NzcV
            `_TEST_ADC_IMM(0, 8'h64, 8'h60, 8'h24, 8'hC1)   // NzCV
            `_TEST_ADC_IMM(0, 8'hF2, 8'hC5, 8'h17, 8'h81)   // NzCv
            `_TEST_ADC_IMM(0, 8'h80, 8'h80, 8'h60, 8'h43)   // nZCV
            `_TEST_ADC_IMM(1, 8'h80, 8'h7F, 8'h66, 8'h03)   // nZCv
            `_TEST_ADC_IMM(0, 8'hFF, 8'h88, 8'hED, 8'h81)   // NzCv
        end
    endtask

    task TEST_SBC_IMM();
        begin
            RESET();
            $display("SBC # [E9]");

            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLD

            `_TEST_SBC_IMM(1, 8'hD7, 8'h21, 8'hB6, 8'h81)   // NzCv
            `_TEST_SBC_IMM(1, 8'hB6, 8'hF0, 8'hC6, 8'h80)   // Nzcv
            `_TEST_SBC_IMM(0, 8'hC6, 8'h64, 8'h61, 8'h41)   // nzCV
            `_TEST_SBC_IMM(1, 8'h61, 8'h4B, 8'h16, 8'h01)   // nzCv
            `_TEST_SBC_IMM(1, 8'h16, 8'h16, 8'h00, 8'h03)   // nZCv
            `_TEST_SBC_IMM(1, 8'h00, 8'h33, 8'hCD, 8'h80)   // Nzcv
        end
    endtask

    task TEST_D_SBC_IMM();
        begin
            RESET();
            $display("SBC # [E9] (decimal)");

            DB = 8'hF8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // SED

            `_TEST_SBC_IMM(1, 8'h97, 8'h12, 8'h85, 8'h81)   // NzCv
            `_TEST_SBC_IMM(1, 8'h98, 8'h82, 8'h16, 8'h01)   // nzCv
            `_TEST_SBC_IMM(1, 8'h83, 8'h95, 8'h88, 8'h80)   // Nzcv
            `_TEST_SBC_IMM(1, 8'h62, 8'h14, 8'h48, 8'h01)   // nzCv
            `_TEST_SBC_IMM(1, 8'h65, 8'h73, 8'h92, 8'h80)   // NzcV
            `_TEST_SBC_IMM(1, 8'h51, 8'h94, 8'h57, 8'hC0)   // NzcV
            `_TEST_SBC_IMM(1, 8'h22, 8'h22, 8'h00, 8'h03)   // nZCv
            `_TEST_SBC_IMM(1, 8'h95, 8'h95, 8'h00, 8'h03)   // nZCv
        end
    endtask

    task TEST_CLV();
        begin
            RESET();
            $display("CLV [B8]");

            DB = 8'h18; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLC

            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLD

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h64; CLK = 1; #5; CLK = 0; #5;   // LDA #64

            DB = 8'h69; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'h72; CLK = 1; #5; CLK = 0; #5;   // ADC #72

            DB = 8'hB8; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'hD6, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3C) | 8'hC0)   // NzcV
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;               // CLV
            `TEST(LAST_ADDR + 0, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hBF)            // v

        end
    endtask

    task TEST_LDx_ZPG();
        begin
            RESET();
            $display("LDA zpg [A5]");

            `SAVE_CURRENT_STATE
            DB = 8'hA5; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h42; CLK = 1; #5; CLK = 0; #5;   // LDA 42h (55h)
            `TEST_ADDRESS(16'h0042);
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h55, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'hA5; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h3F; CLK = 1; #5; CLK = 0; #5;   // LDA 3Fh (CDh)
            `TEST_ADDRESS(16'h003F);
            DB = 8'hCD; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'hCD, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hA5; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hBC; CLK = 1; #5; CLK = 0; #5;   // LDA BCh (00h)
            `TEST_ADDRESS(16'h00BC);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            $display("LDX zpg [A6]");

            `SAVE_CURRENT_STATE
            DB = 8'hA6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h12; CLK = 1; #5; CLK = 0; #5;   // LDX 12h (3Dh)
            `TEST_ADDRESS(16'h0012);
            DB = 8'h3D; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, 8'h3D, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'hA6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h80; CLK = 1; #5; CLK = 0; #5;   // LDX 80h (A8h)
            `TEST_ADDRESS(16'h0080);
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, 8'hA8, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hA6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h73; CLK = 1; #5; CLK = 0; #5;   // LDX 73h (00h)
            `TEST_ADDRESS(16'h0073);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            $display("LDY zpg [A4]");

            `SAVE_CURRENT_STATE
            DB = 8'hA4; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h23; CLK = 1; #5; CLK = 0; #5;   // LDY 23h (61h)
            `TEST_ADDRESS(16'h0023);
            DB = 8'h61; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, 8'h61, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'hA4; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h94; CLK = 1; #5; CLK = 0; #5;   // LDY 94h (BAh)
            `TEST_ADDRESS(16'h0094);
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, 8'hBA, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hA4; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h65; CLK = 1; #5; CLK = 0; #5;   // LDY 65h (00h)
            `TEST_ADDRESS(16'h0065);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, 8'h00, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
        end
    endtask

    task TEST_ORA_ZPG();
        begin
            RESET();
            $display("ORA zpg [05]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDA #00

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h82; CLK = 1; #5; CLK = 0; #5;   // LDX #82                              // Nz

            DB = 8'h05; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'h38; CLK = 1; #5; CLK = 0; #5;   // ORA 38h (00h)
            `TEST_ADDRESS(16'h0038);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h05; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            DB = 8'h5B; CLK = 1; #5; CLK = 0; #5;   // ORA 5Bh (55h)
            `TEST_ADDRESS(16'h005B);
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h05; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h55, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;   // ORA A9h (82h)
            `TEST_ADDRESS(16'h00A9);
            DB = 8'h82; CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'hD7, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_AND_ZPG();
        begin
            RESET();
            $display("AND zpg [25]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hFF; CLK = 1; #5; CLK = 0; #5;   // LDA #FF

            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDX #00                              // nZ

            DB = 8'h25; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'h43; CLK = 1; #5; CLK = 0; #5;   // AND 43h (FFh)
            `TEST_ADDRESS(16'h0043);
            DB = 8'hFF; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h25; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'hFF, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            `SAVE_CURRENT_STATE
            DB = 8'h69; CLK = 1; #5; CLK = 0; #5;   // AND 69h (55h)
            `TEST_ADDRESS(16'h0069);
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h25; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h55, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            DB = 8'hCA; CLK = 1; #5; CLK = 0; #5;   // AND CAh (AAh)
            `TEST_ADDRESS(16'h00CA);
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_EOR_ZPG();
        begin
            RESET();
            $display("EOR zpg [45]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;   // LDA #00

            DB = 8'h45; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'h05; CLK = 1; #5; CLK = 0; #5;   // EOR 05h (AAh)
            `TEST_ADDRESS(16'h0005);
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h45; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'hAA, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            `SAVE_CURRENT_STATE
            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;   // EOR D8h (FFh)
            `TEST_ADDRESS(16'h00D8);
            DB = 8'hFF; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h45; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h55, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            DB = 8'hF0; CLK = 1; #5; CLK = 0; #5;   // EOR F0h (55h)
            `TEST_ADDRESS(16'h00F0);
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_CMPx_ZPG(input [7:0] LOAD, CMP, input [32 * 8 - 1:0] MESSAGE);
        begin
            RESET();
            $display("%0s", MESSAGE);

            DB = LOAD; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h42; CLK = 1; #5; CLK = 0; #5;   // LDx #42

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'h66; CLK = 1; #5; CLK = 0; #5;   // CMP 66h (62h)
            `TEST_ADDRESS(16'h0066);
            DB = 8'h62; CLK = 1; #5; CLK = 0; #5;

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)  // Nzc
            `SAVE_CURRENT_STATE
            DB = 8'h33; CLK = 1; #5; CLK = 0; #5;   // CMP 33h (C4h)
            `TEST_ADDRESS(16'h0033);
            DB = 8'hC4; CLK = 1; #5; CLK = 0; #5;

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7C)            // nzc
            `SAVE_CURRENT_STATE
            DB = 8'h22; CLK = 1; #5; CLK = 0; #5;   // CMP 22h (42h)
            `TEST_ADDRESS(16'h0022);
            DB = 8'h42; CLK = 1; #5; CLK = 0; #5;

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)  // nZC
            `SAVE_CURRENT_STATE
            DB = 8'hA2; CLK = 1; #5; CLK = 0; #5;   // CMP A2h (24h)
            `TEST_ADDRESS(16'h00A2);
            DB = 8'h24; CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)  // nzC
            CLK = 1; #5; CLK = 0; #5;               // NOP

            DB = LOAD; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;   // LDx #D8

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'hB3; CLK = 1; #5; CLK = 0; #5;   // CMP B3h (E5h)
            `TEST_ADDRESS(16'h00B3);
            DB = 8'hE5; CLK = 1; #5; CLK = 0; #5;

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc
            `SAVE_CURRENT_STATE
            DB = 8'h8E; CLK = 1; #5; CLK = 0; #5;   // CMP 9Eh (93h)
            `TEST_ADDRESS(16'h008E);
            DB = 8'h93; CLK = 1; #5; CLK = 0; #5;

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)   // nzC
            `SAVE_CURRENT_STATE
            DB = 8'h51; CLK = 1; #5; CLK = 0; #5;   // CMP 51h (39h)
            `TEST_ADDRESS(16'h0051);
            DB = 8'h39; CLK = 1; #5; CLK = 0; #5;

            DB = CMP; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h81)   // NzC
            `SAVE_CURRENT_STATE
            DB = 8'h27; CLK = 1; #5; CLK = 0; #5;   // CMP 27h (D8h)
            `TEST_ADDRESS(16'h0027);
            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)  // nZC
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_ADC_ZPG();
        begin
            RESET();
            $display("ADC zpg [65]");

            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLD

            `_TEST_ADC_ZPG(0, 8'h22, 8'h33, 8'h4A, 8'h6C, 8'h00);
            `_TEST_ADC_ZPG(0, 8'h6C, 8'h74, 8'h46, 8'hB2, 8'hC0);
            `_TEST_ADC_ZPG(0, 8'hB2, 8'hB6, 8'hF0, 8'hA2, 8'h81);
            `_TEST_ADC_ZPG(1, 8'hA2, 8'hCD, 8'h88, 8'h2B, 8'h41);
            `_TEST_ADC_ZPG(1, 8'h2B, 8'hFF, 8'hD4, 8'h00, 8'h03);
            `_TEST_ADC_ZPG(1, 8'h00, 8'h5D, 8'h42, 8'h43, 8'h00);
        end
    endtask

    task TEST_D_ADC_ZPG();
        begin
            RESET();
            $display("ADC zpg [65] (decimal)");

            DB = 8'hF8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // SED

            `_TEST_ADC_ZPG(0, 8'h22, 8'h05, 8'h33, 8'h55, 8'h00)   // nzcv
            `_TEST_ADC_ZPG(1, 8'h22, 8'h12, 8'h33, 8'h56, 8'h00)   // nzcv
            `_TEST_ADC_ZPG(0, 8'h08, 8'h39, 8'h04, 8'h12, 8'h00)   // nzcv
            `_TEST_ADC_ZPG(0, 8'h09, 8'h58, 8'h09, 8'h18, 8'h00)   // nzcv
            `_TEST_ADC_ZPG(0, 8'h64, 8'h80, 8'h22, 8'h86, 8'hC0)   // NzcV
            `_TEST_ADC_ZPG(0, 8'h64, 8'h8F, 8'h60, 8'h24, 8'hC1)   // NzCV
            `_TEST_ADC_ZPG(0, 8'hF2, 8'hA6, 8'hC5, 8'h17, 8'h81)   // NzCv
            `_TEST_ADC_ZPG(0, 8'h80, 8'hDE, 8'h80, 8'h60, 8'h43)   // nZCV
            `_TEST_ADC_ZPG(1, 8'h80, 8'hEE, 8'h7F, 8'h66, 8'h03)   // nZCv
            `_TEST_ADC_ZPG(0, 8'hFF, 8'hF2, 8'h88, 8'hED, 8'h81)   // NzCv
        end
    endtask

    task TEST_SBC_ZPG();
        begin
            RESET();
            $display("SBC zpg [E5]");

            DB = 8'hD8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLD

            `_TEST_SBC_ZPG(1, 8'hD7, 8'h11, 8'h21, 8'hB6, 8'h81)   // NzCv
            `_TEST_SBC_ZPG(1, 8'hB6, 8'h22, 8'hF0, 8'hC6, 8'h80)   // Nzcv
            `_TEST_SBC_ZPG(0, 8'hC6, 8'h33, 8'h64, 8'h61, 8'h41)   // nzCV
            `_TEST_SBC_ZPG(1, 8'h61, 8'h44, 8'h4B, 8'h16, 8'h01)   // nzCv
            `_TEST_SBC_ZPG(1, 8'h16, 8'h55, 8'h16, 8'h00, 8'h03)   // nZCv
            `_TEST_SBC_ZPG(1, 8'h00, 8'h66, 8'h33, 8'hCD, 8'h80)   // Nzcv
        end
    endtask

    task TEST_D_SBC_ZPG();
        begin
            RESET();
            $display("SBC zpg [E5] (decimal)");

            DB = 8'hF8; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // SED

            `_TEST_SBC_ZPG(1, 8'h97, 8'h11, 8'h12, 8'h85, 8'h81)   // NzCv
            `_TEST_SBC_ZPG(1, 8'h98, 8'h22, 8'h82, 8'h16, 8'h01)   // nzCv
            `_TEST_SBC_ZPG(1, 8'h83, 8'h33, 8'h95, 8'h88, 8'h80)   // Nzcv
            `_TEST_SBC_ZPG(1, 8'h62, 8'h44, 8'h14, 8'h48, 8'h01)   // nzCv
            `_TEST_SBC_ZPG(1, 8'h65, 8'h55, 8'h73, 8'h92, 8'h80)   // NzcV
            `_TEST_SBC_ZPG(1, 8'h51, 8'h66, 8'h94, 8'h57, 8'hC0)   // NzcV
            `_TEST_SBC_ZPG(1, 8'h22, 8'h77, 8'h22, 8'h00, 8'h03)   // nZCv
            `_TEST_SBC_ZPG(1, 8'h95, 8'h88, 8'h95, 8'h00, 8'h03)   // nZCv
        end
    endtask

    task TEST_BIT_ZPG();
        begin
            RESET();
            $display("BIT zpg [24]");

            DB = 8'hA9; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // LDA #55

            DB = 8'h24; CLK = 1; #5; CLK = 0; #5;
            `SAVE_CURRENT_STATE
            DB = 8'h38; CLK = 1; #5; CLK = 0; #5;   // BIT 38h (F0h)
            `TEST_ADDRESS(16'h0038);
            DB = 8'hF0; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h24; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3D) | 8'hC0)   // NVz
            `SAVE_CURRENT_STATE
            DB = 8'h5B; CLK = 1; #5; CLK = 0; #5;   // BIT 5Bh (0Fh)
            `TEST_ADDRESS(16'h005B);
            DB = 8'h0F; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h24; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3D) | 8'h00)   // nvz
            `SAVE_CURRENT_STATE
            DB = 8'h88; CLK = 1; #5; CLK = 0; #5;   // BIT 88h (AAh)
            `TEST_ADDRESS(16'h0088);
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;

            DB = 8'h24; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3D) | 8'h82)   // NvZ
            `SAVE_CURRENT_STATE
            DB = 8'hE4; CLK = 1; #5; CLK = 0; #5;   // BIT E4h (55h)
            `TEST_ADDRESS(16'h00E4);
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h3D) | 8'h40)   // nVz
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_STx_ZPG(input [7:0] LOAD, ST, input [32 * 8 - 1:0] MESSAGE);
        begin
            RESET();
            $display("%0s", MESSAGE);

            DB = LOAD; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // LDx #55

            `SAVE_CURRENT_STATE
            DB = ST; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h22; CLK = 1; #5; CLK = 0; #5;   // STx 22h (55h)
            `TEST_STORE(16'h0022, 8'h55);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

            DB = LOAD; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5;   // LDx #AA

            `SAVE_CURRENT_STATE
            DB = ST; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h44; CLK = 1; #5; CLK = 0; #5;   // STx 44h (AAh)
            `TEST_STORE(16'h0044, 8'hAA);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

            DB = LOAD; CLK = 1; #5; CLK = 0; #5;
            DB = 8'hFD; CLK = 1; #5; CLK = 0; #5;   // LDx #FD

            `SAVE_CURRENT_STATE
            DB = ST; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h92; CLK = 1; #5; CLK = 0; #5;   // STx 92h (FDh)
            `TEST_STORE(16'h0092, 8'hFD);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // NOP
        end
    endtask

    task TEST_ASL_ZPG();
        begin
            RESET();
            $display("ASL zpg [06]");

            DB = 8'h38; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // SEC

            `SAVE_CURRENT_STATE
            DB = 8'h06; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h22; CLK = 1; #5; CLK = 0; #5;   // ASL 22h (50h)
            `TEST_ADDRESS(16'h0022);
            DB = 8'h50; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0022);
            DB = 8'h50; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0022, 8'hA0);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc

            `SAVE_CURRENT_STATE
            DB = 8'h06; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h33; CLK = 1; #5; CLK = 0; #5;   // ASL 33h (A0h)
            `TEST_ADDRESS(16'h0033);
            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0033);
            DB = 8'hA0; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0033, 8'h40);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)   // nzC

            `SAVE_CURRENT_STATE
            DB = 8'h06; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h44; CLK = 1; #5; CLK = 0; #5;   // ASL 44h (40h)
            `TEST_ADDRESS(16'h0044);
            DB = 8'h40; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0044);
            DB = 8'h40; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0044, 8'h80);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc

            `SAVE_CURRENT_STATE
            DB = 8'h06; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // ASL 55h (80h)
            `TEST_ADDRESS(16'h0055);
            DB = 8'h80; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0055);
            DB = 8'h80; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0055, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)   // nZC

            `SAVE_CURRENT_STATE
            DB = 8'h06; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h66; CLK = 1; #5; CLK = 0; #5;   // ASL 66h (00h)
            `TEST_ADDRESS(16'h0066);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0066);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0066, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h02)   // nZc
        end
    endtask

    task TEST_ROL_ZPG();
        begin
            RESET();
            $display("ROL zpg [26]");

            DB = 8'h18; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLC

            `SAVE_CURRENT_STATE
            DB = 8'h26; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h22; CLK = 1; #5; CLK = 0; #5;   // ROL 22h (40h)
            `TEST_ADDRESS(16'h0022);
            DB = 8'h40; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0022);
            DB = 8'h40; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0022, 8'h80);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc

            `SAVE_CURRENT_STATE
            DB = 8'h26; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h33; CLK = 1; #5; CLK = 0; #5;   // ROL 33h (80h)
            `TEST_ADDRESS(16'h0033);
            DB = 8'h80; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0033);
            DB = 8'h80; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0033, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)   // nZC

            `SAVE_CURRENT_STATE
            DB = 8'h26; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h44; CLK = 1; #5; CLK = 0; #5;   // ROL 44h (00h)
            `TEST_ADDRESS(16'h0044);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0044);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0044, 8'h01);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h00)   // nzc

            `SAVE_CURRENT_STATE
            DB = 8'h26; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // ROL 55h (01h)
            `TEST_ADDRESS(16'h0055);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0055);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0055, 8'h02);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h00)   // nzc
        end
    endtask

    task TEST_LSR_ZPG();
        begin
            RESET();
            $display("LSR zpg [46]");

            DB = 8'h38; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // SEC

            `SAVE_CURRENT_STATE
            DB = 8'h46; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h22; CLK = 1; #5; CLK = 0; #5;   // LSR 22h (0Ah)
            `TEST_ADDRESS(16'h0022);
            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0022);
            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0022, 8'h05);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h00)   // nzc

            `SAVE_CURRENT_STATE
            DB = 8'h46; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h33; CLK = 1; #5; CLK = 0; #5;   // LSR 33h (05h)
            `TEST_ADDRESS(16'h0033);
            DB = 8'h05; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0033);
            DB = 8'h05; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0033, 8'h02);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)   // nzC

            `SAVE_CURRENT_STATE
            DB = 8'h46; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h44; CLK = 1; #5; CLK = 0; #5;   // LSR 44h (01h)
            `TEST_ADDRESS(16'h0044);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0044);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0044, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)   // nZC

            `SAVE_CURRENT_STATE
            DB = 8'h46; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // LSR 55h (00h)
            `TEST_ADDRESS(16'h0055);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0055);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0055, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h02)   // nZc
        end
    endtask

    task TEST_ROR_ZPG();
        begin
            RESET();
            $display("ROR zpg [66]");

            DB = 8'h18; CLK = 1; #5; CLK = 0; #5;
            CLK = 1; #5; CLK = 0; #5;               // CLC

            `SAVE_CURRENT_STATE
            DB = 8'h66; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h22; CLK = 1; #5; CLK = 0; #5;   // ROR 22h (02h)
            `TEST_ADDRESS(16'h0022);
            DB = 8'h02; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0022);
            DB = 8'h02; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0022, 8'h01);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h00)   // nzc

            `SAVE_CURRENT_STATE
            DB = 8'h66; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h33; CLK = 1; #5; CLK = 0; #5;   // ROR 33h (03h)
            `TEST_ADDRESS(16'h0033);
            DB = 8'h03; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0033);
            DB = 8'h03; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0033, 8'h01);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h01)   // nzC

            `SAVE_CURRENT_STATE
            DB = 8'h66; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h44; CLK = 1; #5; CLK = 0; #5;   // ROR 44h (01h)
            `TEST_ADDRESS(16'h0044);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0044);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0044, 8'h80);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h81)   // NzC

            `SAVE_CURRENT_STATE
            DB = 8'h66; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h55; CLK = 1; #5; CLK = 0; #5;   // ROR 55h (0Ah)
            `TEST_ADDRESS(16'h0055);
            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0055);
            DB = 8'h0A; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0055, 8'h85);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h80)   // Nzc

            `SAVE_CURRENT_STATE
            DB = 8'h66; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h77; CLK = 1; #5; CLK = 0; #5;   // ROR 77h (00h)
            `TEST_ADDRESS(16'h0077);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0077);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0077, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h02)   // nZc

            `SAVE_CURRENT_STATE
            DB = 8'h66; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h88; CLK = 1; #5; CLK = 0; #5;   // ROR 88h (01h)
            `TEST_ADDRESS(16'h0088);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0088);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0088, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | 8'h03)   // nZC
        end
    endtask

    task TEST_DEC_ZPG();
        begin
            RESET();
            $display("DEC zpg [C6]");

            `SAVE_CURRENT_STATE
            DB = 8'hC6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h22; CLK = 1; #5; CLK = 0; #5;   // DEC 22h (02h)
            `TEST_ADDRESS(16'h0022);
            DB = 8'h02; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0022);
            DB = 8'h02; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0022, 8'h01);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h00)   // nz

            `SAVE_CURRENT_STATE
            DB = 8'hC6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h33; CLK = 1; #5; CLK = 0; #5;   // DEC 33h (01h)
            `TEST_ADDRESS(16'h0033);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0033);
            DB = 8'h01; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0033, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            `SAVE_CURRENT_STATE
            DB = 8'hC6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h44; CLK = 1; #5; CLK = 0; #5;   // DEC 44h (00h)
            `TEST_ADDRESS(16'h0044);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0044);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0044, 8'hFF);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
        end
    endtask

    task TEST_INC_ZPG();
        begin
            RESET();
            $display("INC zpg [E6]");

            `SAVE_CURRENT_STATE
            DB = 8'hE6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h22; CLK = 1; #5; CLK = 0; #5;   // INC 22h (FEh)
            `TEST_ADDRESS(16'h0022);
            DB = 8'hFE; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0022);
            DB = 8'hFE; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0022, 8'hFF);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hE6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h33; CLK = 1; #5; CLK = 0; #5;   // INC 33h (FFh)
            `TEST_ADDRESS(16'h0033);
            DB = 8'hFF; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0033);
            DB = 8'hFF; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0033, 8'h00);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            `SAVE_CURRENT_STATE
            DB = 8'hE6; CLK = 1; #5; CLK = 0; #5;
            DB = 8'h44; CLK = 1; #5; CLK = 0; #5;   // INC 44h (00h)
            `TEST_ADDRESS(16'h0044);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
            `TEST_ADDRESS(16'h0044);
            DB = 8'h00; CLK = 1; #5; CLK = 0; #5;
           `TEST_STORE(16'h0044, 8'h01);
            CLK = 1; #5; CLK = 0; #5;
            `TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h00)   // nz
        end
    endtask

    initial begin
        TEST_CLC_SEC();
        TEST_CLD_SED();
        TEST_LDx_IMM();
        TEST_Txx();
        TEST_INx();
        TEST_DEx();
        TEST_ORA_IMM();
        TEST_AND_IMM();
        TEST_EOR_IMM();
        TEST_ASL_A();
        TEST_ROL_A();
        TEST_LSR_A();
        TEST_ROR_A();
        TEST_CMPx_IMM(8'hA9, 8'hC9, "CMP # [C9]");
        TEST_CMPx_IMM(8'hA2, 8'hE0, "CPX # [E0]");
        TEST_CMPx_IMM(8'hA0, 8'hC0, "CPY # [C0]");
        TEST_ADC_IMM();
        TEST_D_ADC_IMM();
        TEST_SBC_IMM();
        TEST_D_SBC_IMM();
        TEST_CLV();

        TEST_LDx_ZPG();
        TEST_ORA_ZPG();
        TEST_AND_ZPG();
        TEST_EOR_ZPG();
        TEST_CMPx_ZPG(8'hA9, 8'hC5, "CMP zpg [C5]");
        TEST_CMPx_ZPG(8'hA2, 8'hE4, "CPX zpg [E4]");
        TEST_CMPx_ZPG(8'hA0, 8'hC4, "CPY zpg [C4]");
        TEST_ADC_ZPG();
        TEST_D_ADC_ZPG();
        TEST_SBC_ZPG();
        TEST_D_SBC_ZPG();
        TEST_BIT_ZPG();
        TEST_STx_ZPG(8'hA9, 8'h85, "STA zpg [85]");
        TEST_STx_ZPG(8'hA2, 8'h86, "STX zpg [86]");
        TEST_STx_ZPG(8'hA0, 8'h84, "STY zpg [84]");
        TEST_ASL_ZPG();
        TEST_ROL_ZPG();
        TEST_LSR_ZPG();
        TEST_ROR_ZPG();
        TEST_DEC_ZPG();
        TEST_INC_ZPG();

//        _TEST_LAS();
//        _TEST_LAX();
//        _TEST_LXA();
        $finish;
    end

endmodule
