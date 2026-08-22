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


`define SAVE_CURRENT_STATE() \
    LAST_ADDR = ADDRESS; LAST_A = A_OUT; LAST_X = X_OUT; LAST_Y = Y_OUT; LAST_S = S_OUT; LAST_P = P_OUT;

`define TEST(ADDR, A, X, Y, S, P) \
    if ((ADDR) != ADDRESS || (A) != A_OUT || (X) != X_OUT || (Y) != Y_OUT || (S) != S_OUT || (P) != P_OUT) begin \
        ERROR = 1; \
        $display("### EXPECTED PC:%4X A:%X X:%X Y:%X S:%X P:%X RESULT PC:%X A:%X X:%X Y:%X S:%X P:%X LINE %1d", \
            ADDR, A, X, Y, S, P, ADDRESS, A_OUT, X_OUT, Y_OUT, S_OUT, P_OUT, `__LINE__); \
    end

`define TEST_ADDRESS(ADDR) \
    if ((ADDR) != ADDRESS || !RW) begin \
        ERROR = 1; \
        $display("### EXPECTED PC:%4X RW:1 RESULT PC:%4X RW:%b LINE %ld", ADDR, ADDRESS, RW, `__LINE__); \
    end

`define TEST_STORE(ADDR, VALUE) \
    if ((ADDR) != ADDRESS || (VALUE) != DB_OUT || RW) begin \
        ERROR = 1; \
        $display("### EXPECTED PC:%4X DB_OUT:%2X RW:0 RESULT PC:%4X DB_OUT:%2X RW:%b LINE %ld", ADDR, VALUE, ADDRESS, DB_OUT, RW, `__LINE__); \
    end

`define SET_FLAG_C(C) \
    DB = (C) ? 8'h38 : 8'h18; CLK = 1; #5; CLK = 0; #5; /* SEC/CLC */ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5;

`define SET_FLAG_I(C) \
    DB = (C) ? 8'h78 : 8'h58; CLK = 1; #5; CLK = 0; #5; /* SEI/CLI */ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5;

`define SET_FLAG_D(D) \
    DB = (D) ? 8'hF8 : 8'hD8; CLK = 1; #5; CLK = 0; #5; /* SED/CLD */ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5;

`define SET_FLAG_V(V) \
    if (V) begin \
        `SET_FLAG_D(0)  /* CLD */ \
        `LOAD_IMM(8'hA9, 8'h64) /* LDA #64 */ \
        DB = 8'h69; CLK = 1; #5; CLK = 0; #5; /* ADC #72 */ \
        DB = 8'h72; CLK = 1; #5; CLK = 0; #5; \
        DB = 8'hEA; CLK = 1; #5; CLK = 0; #5; /* NOP*/ \
        CLK = 1; #5; CLK = 0; #5; \
    end else begin \
        DB = 8'hB8; CLK = 1; #5; CLK = 0; #5; /* CLV */ \
        `SAVE_CURRENT_STATE \
        CLK = 1; #5; CLK = 0; #5; \
    end

`define NOP_TEST(TEST_ADDR, TEST_A, TEST_X, TEST_Y, TEST_S, TEST_P) \
    DB = 8'hEA; CLK = 1; #5; CLK = 0; #5; /* NOP */ \
    `TEST(TEST_ADDR, TEST_A, TEST_X, TEST_Y, TEST_S, TEST_P) \
    CLK = 1; #5; CLK = 0; #5;

`define LOAD_IMM(OPCODE, IMM) \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* LDx #*/ \
    `SAVE_CURRENT_STATE \
    DB = (IMM); CLK = 1; #5; CLK = 0; #5;

`define LOAD_SP(VALUE) \
    `LOAD_IMM(8'hA2, VALUE) /* LDX # */ \
    DB = 8'h9A; CLK = 1; #5; CLK = 0; #5; /* TXS */ \
    CLK = 1; #5; CLK = 0; #5;

`define JUMP(LADDR, HADDR) \
    DB = 8'h4C; CLK = 1; #5; CLK = 0; #5; /* JMP abs */ \
    `SAVE_CURRENT_STATE \
    DB = LADDR; CLK = 1; #5; CLK = 0; #5; \
    DB = HADDR; CLK = 1; #5; CLK = 0; #5;

`define _TEST_SBX(ACC, REG_X, IMM, FLAG) \
    `LOAD_IMM(8'hA9, ACC)       /* LDX #02 */ \
    `LOAD_IMM(8'hA2, REG_X)     /* LDX #02 */ \
    DB = 8'hCB; CLK = 1; #5; CLK = 0; #5;   /* SBX # */ \
    `SAVE_CURRENT_STATE \
    DB = IMM; CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, (ACC & REG_X) - IMM, LAST_Y, LAST_S, \
        (LAST_P & 8'h7C) | (FLAG))

`define _TEST_ALU_IMM(OPCODE, ACC, IMM, CARRY, RESULT, FLAG_MASK, FLAG) \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = (IMM); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, RESULT, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_LOAD_IMM(OPCODE, IMM, REGISTER, FLAG) \
    `LOAD_IMM(OPCODE, IMM) \
    `NOP_TEST(LAST_ADDR + 2, REGISTER == 0 ? (IMM) : LAST_A, REGISTER == 1 ? (IMM) : LAST_X, \
        REGISTER == 2 ? (IMM) : LAST_Y, LAST_S, (LAST_P & 8'h7D) | (FLAG))

`define _TEST_SHIFT_IMM(OPCODE, ACC, CARRY, RESULT, FLAG_MASK, FLAG) \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 1, RESULT, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_ZPG(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    LOW_ADDR = $random; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE*/ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, RESULT, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_STORE_ZPG(STORE_OPCODE, LOAD_OPCODE) \
    LOW_ADDR = $random; VALUE = $random; VALUE2 = $random; \
    `LOAD_IMM(LOAD_OPCODE, VALUE) /* LDx # */ \
    if ((STORE_OPCODE) == 8'h87) begin `LOAD_IMM(8'hA2, VALUE2) end /* LDX # */ \
    DB = (STORE_OPCODE); CLK = 1; #5; CLK = 0; #5; /* STx zpg */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ 8'h00, LOW_ADDR }, (STORE_OPCODE) == 8'h87 ? VALUE & VALUE2 : VALUE) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_LOAD_ZPG(OPCODE, MEM_VALUE, REGISTER, FLAG) \
    LOW_ADDR = $random; \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* LDx zpg */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, REGISTER == 0 || REGISTER == 3 ? (MEM_VALUE) : LAST_A, \
        REGISTER == 1 || REGISTER == 3 ? (MEM_VALUE) : LAST_X, \
        REGISTER == 2 ? (MEM_VALUE) : LAST_Y, LAST_S, (LAST_P & 8'h7D) | (FLAG))

`define _TEST_CMP_ZPG(CMP_OPCODE, LOAD_OPCODE, LOAD_VALUE, MEM_VALUE, FLAG) \
    LOW_ADDR = $random; \
    `LOAD_IMM(LOAD_OPCODE, LOAD_VALUE) /* LDx # */ \
    DB = (CMP_OPCODE); CLK = 1; #5; CLK = 0; #5; /* CPx abs */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | (FLAG))

`define _TEST_ALU_RMW_ZPG(OPCODE, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    LOW_ADDR = $random; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ 8'h00, LOW_ADDR }, RESULT) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_ABS(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    LOW_ADDR = $random; HIGH_ADDR = $random; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    DB = (HIGH_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, RESULT, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_STORE_ABS(STORE_OPCODE, LOAD_OPCODE) \
    LOW_ADDR = $random; HIGH_ADDR = $random; VALUE = $random; VALUE2 = $random; \
    `LOAD_IMM(LOAD_OPCODE, VALUE) /* LDx # */ \
    if ((STORE_OPCODE) == 8'h8F) begin `LOAD_IMM(8'hA2, VALUE2) end \
    DB = (STORE_OPCODE); CLK = 1; #5; CLK = 0; #5; /* STx abs */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    DB = (HIGH_ADDR); CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, LOW_ADDR }, (STORE_OPCODE) == 8'h8F ? VALUE & VALUE2 : VALUE) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_LOAD_ABS(OPCODE, MEM_VALUE, REGISTER, FLAG) \
    LOW_ADDR = $random; HIGH_ADDR = $random; \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* LDx abs */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    DB = (HIGH_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, REGISTER == 0 || REGISTER == 3? (MEM_VALUE) : LAST_A, \
        REGISTER == 1 || REGISTER == 3 ? (MEM_VALUE) : LAST_X, \
        REGISTER == 2 ? (MEM_VALUE) : LAST_Y, LAST_S, (LAST_P & 8'h7D) | (FLAG))

`define _TEST_CMP_ABS(CMP_OPCODE, LOAD_OPCODE, LOAD_VALUE, MEM_VALUE, FLAG) \
    LOW_ADDR = $random; HIGH_ADDR = $random; \
    `LOAD_IMM(LOAD_OPCODE, LOAD_VALUE) /* LDx # */ \
    DB = (CMP_OPCODE); CLK = 1; #5; CLK = 0; #5; /* CPx abs */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    DB = (HIGH_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7C) | (FLAG))

`define _TEST_ALU_RMW_ABS(OPCODE, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    LOW_ADDR = $random; HIGH_ADDR = $random; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    DB = (HIGH_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_ADDR }) \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, LOW_ADDR }, RESULT) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_ZPX(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    LOW_ADDR = $random; REG_XY = $random; \
    LOW_ADDR_TMP = LOW_ADDR + REG_XY; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    `LOAD_IMM(8'hA2, REG_XY) /* LDX # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR_TMP }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, RESULT, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_STORE_ZPX(STORE_OPCODE, LOAD_OPCODE, LOAD_OPCODE2) \
    LOW_ADDR = $random; REG_XY = $random; VALUE = $random; VALUE2 = $random; \
    LOW_ADDR_TMP = LOW_ADDR + REG_XY; \
    `LOAD_IMM(LOAD_OPCODE, VALUE) /* LDx # */ \
    if ((STORE_OPCODE) == 8'h97) begin `LOAD_IMM(8'hA2, VALUE2) end /* LDX # */ \
    `LOAD_IMM(LOAD_OPCODE2, REG_XY) /* LDx # */ \
    DB = (STORE_OPCODE); CLK = 1; #5; CLK = 0; #5; /* STx zpg */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ 8'h00, LOW_ADDR_TMP }, (STORE_OPCODE) == 8'h97 ? VALUE & VALUE2 : VALUE) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_LOAD_ZPX(LOAD_OPCODE, LOAD_OPCODE2, MEM_VALUE, REGISTER, FLAG) \
    LOW_ADDR = $random; REG_XY = $random; \
    LOW_ADDR_TMP = LOW_ADDR + REG_XY; \
    `LOAD_IMM(LOAD_OPCODE2, REG_XY) /* LDx # */ \
    DB = (LOAD_OPCODE); CLK = 1; #5; CLK = 0; #5; /* LDx zpg */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR_TMP }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, REGISTER == 0 || REGISTER == 3? (MEM_VALUE) : LAST_A, \
        REGISTER == 1 || REGISTER == 3 ? (MEM_VALUE) : LAST_X, \
        REGISTER == 2 ? (MEM_VALUE) : LAST_Y, LAST_S, (LAST_P & 8'h7D) | (FLAG))

`define _TEST_CMP_ZPX(ACC, MEM_VALUE, FLAG) \
    `_TEST_ALU_ZPX(8'hD5, ACC, MEM_VALUE, 0, LAST_A, 8'h7C, FLAG)

`define _TEST_ALU_RMW_ZPX(OPCODE, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    LOW_ADDR = $random; REG_XY = $random; \
    LOW_ADDR_TMP = LOW_ADDR + REG_XY; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA2, REG_XY) /* LDX # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR }) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR_TMP }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR_TMP }) \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ 8'h00, LOW_ADDR_TMP }, RESULT) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_INDX(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    ADDR8 = $random; REG_XY = $random; LOW_ADDR = $random; HIGH_ADDR = $random; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    `LOAD_IMM(8'hA2, REG_XY) /* LDX # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = (ADDR8); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    LOW_ADDR_TMP = ADDR8 + REG_XY; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR_TMP }) \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    LOW_ADDR_TMP = ADDR8 + REG_XY + 1; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR_TMP }) \
    DB = (HIGH_ADDR); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_ADDR }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, RESULT, (OPCODE) == 8'hA3 ? RESULT : LAST_X, LAST_Y, LAST_S, \
        (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_STORE_INDX(OPCODE) \
    ADDR8 = $random; LOW_ADDR = $random; HIGH_ADDR = $random; REG_XY = $random; VALUE = $random; \
    LOW_ADDR_TMP = LOW_ADDR + REG_XY; \
    `LOAD_IMM(8'hA9, VALUE) /* LDA # */ \
    `LOAD_IMM(8'hA2, REG_XY) /* LDX # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* STA/SAX (ind,X) */ \
    `SAVE_CURRENT_STATE \
    DB = (ADDR8); CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    LOW_ADDR_TMP = ADDR8 + REG_XY; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR_TMP }) \
    DB = (LOW_ADDR); CLK = 1; #5; CLK = 0; #5; \
    LOW_ADDR_TMP = ADDR8 + REG_XY + 1; \
    `TEST_ADDRESS({ 8'h00, LOW_ADDR_TMP }) \
    DB = (HIGH_ADDR); CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, LOW_ADDR }, (OPCODE) == 8'h83 ? VALUE & REG_XY : VALUE) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_LOAD_INDX(MEM_VALUE, FLAG, TEST_X) \
    `_TEST_ALU_INDX(TEST_X ? 8'hA3 : 8'hA1, 8'h00, MEM_VALUE, 0, MEM_VALUE, 8'h7C, FLAG)

`define _TEST_CMP_INDX(ACC, MEM_VALUE, FLAG) \
    `_TEST_ALU_INDX(8'hC1, ACC, MEM_VALUE, 0, LAST_A, 8'h7C, FLAG)

`define _TEST_PHA() \
    VALUE = $random; ADDR8 = $random; \
    `LOAD_IMM(8'hA9, VALUE) /* LDA # */ \
    `LOAD_SP(ADDR8) /* LDX #/TXS */ \
    DB = 8'h48; CLK = 1; #5; CLK = 0; #5; /* PHA*/ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ 8'h01, ADDR8 }, VALUE) \
    CLK = 0; #5; \
    ADDR8 = ADDR8 - 1; \
    `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, ADDR8, LAST_P)

`define _TEST_PHP(ACC, OVERFLOW, DECIMAL, INT, CARRY, FLAG) \
    ADDR8 = $random; \
    `LOAD_SP(ADDR8) /* LDX #/TXS */ \
    `SET_FLAG_V(OVERFLOW) /* CLV/ADD */ \
    `SET_FLAG_D(DECIMAL) /* CLD/SED */ \
    `SET_FLAG_I(INT) /* CLI/SEI */ \
    `SET_FLAG_C(CARRY)  /* CLC/SEC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    DB = 8'h08; CLK = 1; #5; CLK = 0; #5; /* PHP */ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ 8'h01, ADDR8 }, FLAG) \
    CLK = 0; #5; \
    ADDR8 = ADDR8 - 1; \
    `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, ADDR8, LAST_P)

`define _TEST_PULL(PLA, MEM_VALUE, FLAG_MASK, FLAG) \
    ADDR8 = $random; \
    `LOAD_SP(ADDR8) /* LDX #/TXS */ \
    DB = PLA ? 8'h68 : 8'h28; CLK = 1; #5; CLK = 0; #5; /* PLA/PLP */ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = ADDR8 + 1; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 1, PLA ? (MEM_VALUE) : LAST_A, LAST_X, LAST_Y, ADDR8, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_JMP_ABS() \
    LOW_ADDR = $random; HIGH_ADDR = $random; \
    `JUMP(LOW_ADDR, HIGH_ADDR) \
    LAST_ADDR = { HIGH_ADDR, LOW_ADDR }; LAST_ADDR = LAST_ADDR + 1; \
    `NOP_TEST(LAST_ADDR, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_JMP_IND() \
    LOW_ADDR = $random; HIGH_ADDR = $random; \
    DB = 8'h6C; CLK = 1; #5; CLK = 0; #5; /* JMP ind */ \
    `SAVE_CURRENT_STATE \
    DB = LOW_ADDR; CLK = 1; #5; CLK = 0; #5; \
    DB = HIGH_ADDR; CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_ADDR }) \
    ADDR8 = $random; \
    DB = ADDR8; CLK = 1; #5; CLK = 0; #5; \
    LOW_ADDR = LOW_ADDR + 1; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_ADDR }) \
    HIGH_ADDR = $random; \
    DB = HIGH_ADDR; CLK = 1; #5; CLK = 0; #5; \
    LAST_ADDR = { HIGH_ADDR, ADDR8 }; LAST_ADDR = LAST_ADDR + 1; \
    `NOP_TEST(LAST_ADDR, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define PRE_BRANCH(OPCODE, LOW_JMP_ADDR, HIGH_JMP_ADDR, BR_OFFSET) \
    `JUMP(LOW_JMP_ADDR, HIGH_JMP_ADDR) \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = (BR_OFFSET); CLK = 1; #5; CLK = 0; #5;

`define _TEST_BRANCH2(OPCODE) \
    `PRE_BRANCH(OPCODE, $random, $random, $random) \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_BRANCH3(OPCODE, LOW_JMP_ADDR, BR_OFFSET, LOW_BR_ADDR) \
    HIGH_ADDR = $random; \
    `PRE_BRANCH(OPCODE, LOW_JMP_ADDR, HIGH_ADDR, BR_OFFSET) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, LOW_BR_ADDR }) \
    LAST_ADDR = { HIGH_ADDR, LOW_BR_ADDR }; LAST_ADDR = LAST_ADDR + 1; \
    `NOP_TEST(LAST_ADDR, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_BRANCH4(OPCODE, LOW_JMP_ADDR, HIGH_JMP_ADDR, BR_OFFSET, LOW_BR_ADDR, HIGH_BR_ADDR) \
    `PRE_BRANCH(OPCODE, LOW_JMP_ADDR, HIGH_JMP_ADDR, BR_OFFSET) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_JMP_ADDR, LOW_BR_ADDR }) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_BR_ADDR, LOW_BR_ADDR }) \
    LAST_ADDR = { HIGH_BR_ADDR, LOW_BR_ADDR }; LAST_ADDR = LAST_ADDR + 1; \
    `NOP_TEST(LAST_ADDR, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define PRE_TEST_ALU_INDY(OPCODE, ACC, MEM_VALUE, CARRY) \
    ADDR8 = $random; HIGH_ADDR = $random; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    `LOAD_IMM(8'hA0, REG_XY) /* LDY # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = ADDR8; CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h00, ADDR8 }) \
    DB = LOW_ADDR; CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = ADDR8 + 1; \
    `TEST_ADDRESS({ 8'h00, ADDR8 }) \
    DB = HIGH_ADDR; CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = LOW_ADDR + REG_XY; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5;

`define _TEST_ALU_INDY5(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR > 255); \
    `PRE_TEST_ALU_INDY(OPCODE, ACC, MEM_VALUE, CARRY) \
    `NOP_TEST(LAST_ADDR + 2, RESULT, (OPCODE) == 8'hB3 ? RESULT : LAST_X, LAST_Y, LAST_S, \
        (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_INDY6(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR <= 255); \
    `PRE_TEST_ALU_INDY(OPCODE, ACC, MEM_VALUE, CARRY) \
    HIGH_ADDR = HIGH_ADDR + 1; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, RESULT, (OPCODE) == 8'hB3 ? RESULT : LAST_X, LAST_Y, LAST_S, \
        (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_STORE_INDY5() \
    VALUE = $random; \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR > 255); \
    `PRE_TEST_ALU_INDY(8'h91, VALUE, 8'h00, 0) \
    CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, ADDR8 }, VALUE) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_STORE_INDY6() \
    VALUE = $random; \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR <= 255); \
    `PRE_TEST_ALU_INDY(8'h91, VALUE, 8'h00, 0) \
    HIGH_ADDR = HIGH_ADDR + 1; \
    CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, ADDR8 }, VALUE) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 2, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_LOAD_INDY5(MEM_VALUE, FLAG, TEST_X) \
    `_TEST_ALU_INDY5(TEST_X ? 8'hB3 : 8'hB1, 8'h00, MEM_VALUE, 0, MEM_VALUE, 8'h7D, FLAG)

`define _TEST_LOAD_INDY6(MEM_VALUE, FLAG, TEST_X) \
    `_TEST_ALU_INDY6(TEST_X ? 8'hB3 : 8'hB1, 8'h00, MEM_VALUE, 0, MEM_VALUE, 8'h7D, FLAG)

`define _TEST_CMP_INDY5(ACC, MEM_VALUE, FLAG) \
    `_TEST_ALU_INDY5(8'hD1, ACC, MEM_VALUE, 0, LAST_A, 8'h7C, FLAG)

`define _TEST_CMP_INDY6(ACC, MEM_VALUE, FLAG) \
    `_TEST_ALU_INDY6(8'hD1, ACC, MEM_VALUE, 0, LAST_A, 8'h7C, FLAG)

`define PRE_TEST_ALU_ABSXY(OPCODE, OPCODE_XY, ACC, MEM_VALUE, CARRY) \
    HIGH_ADDR = $random; \
    `SET_FLAG_C(CARRY) /* SEC/CLC */ \
    `LOAD_IMM(8'hA9, ACC) /* LDA # */ \
    `LOAD_IMM(OPCODE_XY, REG_XY) /* LDx # */ \
    DB = (OPCODE); CLK = 1; #5; CLK = 0; #5; /* OPCODE */ \
    `SAVE_CURRENT_STATE \
    DB = LOW_ADDR; CLK = 1; #5; CLK = 0; #5; \
    DB = HIGH_ADDR; CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = LOW_ADDR + REG_XY; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    DB = (MEM_VALUE); CLK = 1; #5; CLK = 0; #5;

`define _TEST_ALU_ABSXY4(OPCODE, OPCODE_XY, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR > 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, OPCODE_XY, ACC, MEM_VALUE, CARRY) \
    `NOP_TEST(LAST_ADDR + 3, RESULT, (OPCODE) == 8'hBF ? RESULT : LAST_X, LAST_Y, LAST_S, \
        (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_ABSX4(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    `_TEST_ALU_ABSXY4(OPCODE, 8'hA2, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG)

`define _TEST_ALU_ABSY4(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    `_TEST_ALU_ABSXY4(OPCODE, 8'hA0, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG)

`define _TEST_ALU_ABSXY5(OPCODE, OPCODE_XY, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR <= 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, OPCODE_XY, ACC, MEM_VALUE, CARRY) \
    HIGH_ADDR = HIGH_ADDR + 1; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, RESULT, (OPCODE) == 8'hBF ? RESULT : LAST_X, LAST_Y, LAST_S, \
        (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_ABSX5(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    `_TEST_ALU_ABSXY5(OPCODE, 8'hA2, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG)

`define _TEST_ALU_ABSY5(OPCODE, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    `_TEST_ALU_ABSXY5(OPCODE, 8'hA0, ACC, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG)

`define _TEST_STORE_ABSXY4(OPCODE, OPCODE_XY) \
    VALUE = $random; \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR > 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, OPCODE_XY, VALUE, 8'h00, 0) \
    CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, ADDR8 }, VALUE) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_STORE_ABSX4() \
    `_TEST_STORE_ABSXY4(8'h9D, 8'hA2)

`define _TEST_STORE_ABSY4() \
    `_TEST_STORE_ABSXY4(8'h99, 8'hA0)

`define _TEST_STORE_ABSXY5(OPCODE, OPCODE_XY) \
    VALUE = $random; \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR <= 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, OPCODE_XY, VALUE, 8'h00, 0) \
    HIGH_ADDR = HIGH_ADDR + 1; \
    CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, ADDR8 }, VALUE) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P)

`define _TEST_STORE_ABSX5() \
    `_TEST_STORE_ABSXY5(8'h9D, 8'hA2)

`define _TEST_STORE_ABSY5() \
    `_TEST_STORE_ABSXY5(8'h99, 8'hA0)

`define _TEST_LOAD_ABSX4(OPCODE, OPCODE_XY, MEM_VALUE, REGISTER, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR > 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, OPCODE_XY, 0, MEM_VALUE, 0) \
    `NOP_TEST(LAST_ADDR + 3, REGISTER == 0 ? (MEM_VALUE) : LAST_A, REGISTER == 1 ? (MEM_VALUE) : LAST_X, \
        REGISTER == 2 ? (MEM_VALUE) : LAST_Y, LAST_S, (LAST_P & 8'h7D) | (FLAG))

`define _TEST_LOAD_ABSY4(MEM_VALUE, FLAG, TEST_X) \
    `_TEST_ALU_ABSXY4(TEST_X ? 8'hBF : 8'hB9, 8'hA0, 8'h00, MEM_VALUE, 0, MEM_VALUE, 8'h7D, FLAG)

`define _TEST_LOAD_ABSX5(OPCODE, OPCODE_XY, MEM_VALUE, REGISTER, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR <= 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, OPCODE_XY, 0, MEM_VALUE, 0) \
    HIGH_ADDR = HIGH_ADDR + 1; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, REGISTER == 0 ? (MEM_VALUE) : LAST_A, REGISTER == 1 ? (MEM_VALUE) : LAST_X, \
        REGISTER == 2 ? (MEM_VALUE) : LAST_Y, LAST_S, (LAST_P & 8'h7D) | (FLAG))

`define _TEST_LOAD_ABSY5(MEM_VALUE, FLAG, TEST_X) \
    `_TEST_ALU_ABSXY5(TEST_X ? 8'hBF : 8'hB9, 8'hA0, 8'h00, MEM_VALUE, 0, MEM_VALUE, 8'h7D, FLAG)

`define _TEST_CMP_ABSX4(ACC, MEM_VALUE, FLAG) \
    `_TEST_ALU_ABSX4(8'hDD, ACC, MEM_VALUE, 0, LAST_A, 8'h7C, FLAG)

`define _TEST_CMP_ABSY4(ACC, MEM_VALUE, FLAG) \
    `_TEST_ALU_ABSY4(8'hD9, ACC, MEM_VALUE, 0, LAST_A, 8'h7C, FLAG)

`define _TEST_CMP_ABSX5(ACC, MEM_VALUE, FLAG) \
    `_TEST_ALU_ABSX5(8'hDD, ACC, MEM_VALUE, 0, LAST_A, 8'h7C, FLAG)

`define _TEST_CMP_ABSY5(ACC, MEM_VALUE, FLAG) \
    `_TEST_ALU_ABSY5(8'hD9, ACC, MEM_VALUE, 0, LAST_A, 8'h7C, FLAG)

`define _TEST_ALU_RMW_ABSX6(OPCODE, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR > 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, 8'hA2, 0, MEM_VALUE, CARRY) \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, ADDR8 }, RESULT) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_RMW_ABSX6_2(OPCODE, MEM_VALUE, ACC, RESULT, FLAG_MASK, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR > 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, 8'hA2, ACC, MEM_VALUE, 0) \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, ADDR8 }, RESULT) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_RMW_ABSX7(OPCODE, MEM_VALUE, CARRY, RESULT, FLAG_MASK, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR <= 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, 8'hA2, 0, MEM_VALUE, CARRY) \
    HIGH_ADDR = HIGH_ADDR + 1; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, ADDR8 }, RESULT) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_ALU_RMW_ABSX7_2(OPCODE, MEM_VALUE, ACC, RESULT, FLAG_MASK, FLAG) \
    do begin REG_XY = $random; LOW_ADDR = $random; end while (REG_XY + LOW_ADDR <= 255); \
    `PRE_TEST_ALU_ABSXY(OPCODE, 8'hA2, ACC, MEM_VALUE, 0) \
    HIGH_ADDR = HIGH_ADDR + 1; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ HIGH_ADDR, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; \
    `TEST_STORE({ HIGH_ADDR, ADDR8 }, RESULT) \
    CLK = 0; #5; \
    `NOP_TEST(LAST_ADDR + 3, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & (FLAG_MASK)) | (FLAG))

`define _TEST_JSR() \
    ADDR8 = $random; LOW_ADDR = $random; HIGH_ADDR = $random; \
    `LOAD_SP(ADDR8); \
    DB = 8'h20; CLK = 1; #5; CLK = 0; #5; /* JSR abs */ \
    `SAVE_CURRENT_STATE \
    DB = LOW_ADDR; CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    LAST_ADDR = LAST_ADDR + 1; \
    CLK = 1; #5;  \
    `TEST_STORE({ 8'h01, ADDR8 }, LAST_ADDR[15:8]) \
    CLK = 0; #5; \
    ADDR8 = ADDR8 - 1; \
    CLK = 1; #5; \
    `TEST_STORE({ 8'h01, ADDR8 }, LAST_ADDR[7:0]) \
    CLK = 0; #5; \
    DB = HIGH_ADDR; CLK = 1; #5; CLK = 0; #5; \
    LAST_ADDR = { HIGH_ADDR, LOW_ADDR }; \
    `TEST_ADDRESS(LAST_ADDR) \
    LAST_ADDR = LAST_ADDR + 1; ADDR8 = ADDR8 - 1; \
    `NOP_TEST(LAST_ADDR, LAST_A, LAST_X, LAST_Y, ADDR8, LAST_P)

`define _TEST_RTI() \
    ADDR8 = $random; VALUE = $random; LOW_ADDR = $random; HIGH_ADDR = $random; \
    `LOAD_SP(ADDR8); \
    DB = 8'h40; CLK = 1; #5; CLK = 0; #5; /* RTI */ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = ADDR8 + 1; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    DB = VALUE; CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = ADDR8 + 1; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    DB = LOW_ADDR; CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = ADDR8 + 1; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    DB = HIGH_ADDR; CLK = 1; #5; CLK = 0; #5; \
    LAST_ADDR = { HIGH_ADDR, LOW_ADDR }; \
    `TEST_ADDRESS(LAST_ADDR) \
    LAST_ADDR = LAST_ADDR + 1; \
    `NOP_TEST(LAST_ADDR, LAST_A, LAST_X, LAST_Y, ADDR8, (LAST_P & 8'h30) | (VALUE & 8'hCF))

`define _TEST_RTS() \
    ADDR8 = $random; LOW_ADDR = $random; HIGH_ADDR = $random; \
    `LOAD_SP(ADDR8); \
    DB = 8'h60; CLK = 1; #5; CLK = 0; #5; /* RTS */ \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = ADDR8 + 1; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    DB = LOW_ADDR; CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = ADDR8 + 1; \
    `TEST_ADDRESS({ 8'h01, ADDR8 }) \
    DB = HIGH_ADDR; CLK = 1; #5; CLK = 0; #5; \
    LAST_ADDR = { HIGH_ADDR, LOW_ADDR }; \
    `TEST_ADDRESS(LAST_ADDR) \
    CLK = 1; #5; CLK = 0; #5; \
    LAST_ADDR = LAST_ADDR + 2; \
    `NOP_TEST(LAST_ADDR, LAST_A, LAST_X, LAST_Y, ADDR8, LAST_P)

`define _TEST_BRK() \
    LOW_ADDR = $random; HIGH_ADDR = $random; \
    DB = 8'h00; CLK = 1; #5; CLK = 0; #5; /* BRK */ \
    ADDR8 = S_OUT; \
    `SAVE_CURRENT_STATE \
    CLK = 1; #5; CLK = 0; #5; \
    LAST_ADDR = LAST_ADDR + 1; \
    CLK = 1; #5; \
    `TEST_STORE({ 8'h01, ADDR8 }, LAST_ADDR[15:8]) \
    CLK = 0; #5; \
    ADDR8 = ADDR8 - 1; \
    CLK = 1; #5; \
    `TEST_STORE({ 8'h01, ADDR8 }, LAST_ADDR[7:0]) \
    CLK = 1; #5; CLK = 0; #5; \
    ADDR8 = ADDR8 - 1; \
    CLK = 1; #5;  \
    `TEST_STORE({ 8'h01, ADDR8 }, LAST_P) \
    CLK = 0; #5; \
    ADDR8 = ADDR8 - 1; \
    `TEST_ADDRESS({ 16'hFFFE }) \
    DB = LOW_ADDR; CLK = 1; #5; CLK = 0; #5; \
    `TEST_ADDRESS({ 16'hFFFF }) \
    DB = HIGH_ADDR; CLK = 1; #5; CLK = 0; #5; \
    LAST_ADDR = { HIGH_ADDR, LOW_ADDR }; \
    `TEST_ADDRESS(LAST_ADDR) \
    LAST_ADDR = LAST_ADDR + 1; \
    `NOP_TEST(LAST_ADDR, LAST_A, LAST_X, LAST_Y, ADDR8, (LAST_P | 8'h04))


module OPCODE_tb();
    reg  ERROR = 1, RST = 1, CLK = 1;
    wire RW;
    reg  [7:0] DB = 0;
    wire [15:0] ADDRESS, PC;
    reg  [15:0] LAST_ADDR = 0;
    reg  [7:0] LAST_A = 0, LAST_X = 0, LAST_Y = 0, LAST_S = 0, LAST_P = 0, LOW_ADDR_TMP = 0;
    wire [7:0] A_OUT, X_OUT, Y_OUT, S_OUT, P_OUT, DB_OUT;
    reg  [7:0] ADDR8 = 0, REG_XY = 0, LOW_ADDR = 0, HIGH_ADDR = 0, VALUE = 0, VALUE2 = 0;

    UM6507_TOP cpu(RW, ADDRESS, DB_OUT, DB, 1, CLK, RST, PC, S_OUT, X_OUT, Y_OUT, A_OUT, P_OUT);

    task RESET_IF_ERROR();
        begin
            if (ERROR) begin
                ERROR = 0; DB = 0;
                CLK = 1; RST = 1; #5; CLK = 0; #5;
                CLK = 1; #5; CLK = 0; #5;
                CLK = 1; RST = 0; #5; CLK = 0; #5;
                CLK = 1; #5; CLK = 0; #5;
                CLK = 1; #5; CLK = 0; #5;
                CLK = 1; #5; CLK = 0; #5;
                CLK = 1; #5; CLK = 0; #5;
                CLK = 1; #5; CLK = 0; #5;
                CLK = 1; #5; CLK = 0; #5;
                CLK = 1; #5; CLK = 0; #5;
            end
        end
    endtask

    task TEST_CLC_SEC();
        begin
            RESET_IF_ERROR();
            $display("CLC/SEC [18/38]");

            `SET_FLAG_C(0)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hFE)            // c

            `SET_FLAG_C(1)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'hFE) | 8'h01)  // C

            `SET_FLAG_C(0)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hFE)            // c
        end
    endtask

    task TEST_CLI_SEI();
        begin
            RESET_IF_ERROR();
            $display("CLI/SEI [58/78]");

            `SET_FLAG_I(0)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hFB)            // i

            `SET_FLAG_I(1)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'hFB) | 8'h04)  // I

            `SET_FLAG_I(0)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hFB)            // i
        end
    endtask

    task TEST_CLV();
        begin
            RESET_IF_ERROR();
            $display("CLV [B8]");

            `SET_FLAG_V(0)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hBF)            // v

            `SET_FLAG_V(1)
            if ((P_OUT & 8'h40) != 8'h40) begin                                                 // V
                ERROR = 1;
                $display("### EXPECTED overflow flag LINE %ld", `__LINE__);
            end

            `SET_FLAG_V(0)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hBF)            // v
        end
    endtask

    task TEST_CLD_SED();
        begin
            RESET_IF_ERROR();
            $display("CLD/SED [D8/F8]");

            `SET_FLAG_D(0)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hF7)            // d

            `SET_FLAG_D(1)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'hF7) | 8'h08)  // D

            `SET_FLAG_D(0)
            `NOP_TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, LAST_S, LAST_P & 8'hF7)            // d
        end
    endtask

    task TEST_LDx_IMM();
        begin
            RESET_IF_ERROR();
            $display("LDA # [A9]");

            `_TEST_LOAD_IMM(8'hA9, 8'h3F, 0, 8'h00);  // nz
            `_TEST_LOAD_IMM(8'hA9, 8'hF3, 0, 8'h80);  // Nz
            `_TEST_LOAD_IMM(8'hA9, 8'h00, 0, 8'h02);  // nZ

            $display("LDX # [A2]");

            `_TEST_LOAD_IMM(8'hA2, 8'h33, 1, 8'h00);  // nz
            `_TEST_LOAD_IMM(8'hA2, 8'hBF, 1, 8'h80);  // Nz
            `_TEST_LOAD_IMM(8'hA2, 8'h00, 1, 8'h02);  // nZ

            $display("LDY # [A0]");

            `_TEST_LOAD_IMM(8'hA0, 8'h1F, 2, 8'h00);  // nz
            `_TEST_LOAD_IMM(8'hA0, 8'hEA, 2, 8'h80);  // Nz
            `_TEST_LOAD_IMM(8'hA0, 8'h00, 2, 8'h02);  // nZ
        end
    endtask

    task TEST_Txx();
        begin
            RESET_IF_ERROR();
            $display("TAX/TAY [AA/A8]");

            `LOAD_IMM(8'hA9, 8'h55)     // LDA #55

            `SAVE_CURRENT_STATE
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h55, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h55, LAST_S, LAST_P & 8'h7D)             // nz

            `LOAD_IMM(8'hA9, 8'hCD)     // LDA #CD

            `SAVE_CURRENT_STATE
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAX
            `TEST(LAST_ADDR + 1, LAST_A, 8'hCD, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'hCD, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `LOAD_IMM(8'hA9, 8'h00)     // LDA #00

            `SAVE_CURRENT_STATE
            DB = 8'hAA; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            `SAVE_CURRENT_STATE
            DB = 8'hA8; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h00, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            $display("TXA/TXS [8A/9A]");

            `LOAD_IMM(8'hA2, 8'h3D)     // LDX #3D

            `SAVE_CURRENT_STATE
            DB = 8'h8A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXA
            `TEST(LAST_ADDR + 1, 8'h3D, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `SAVE_CURRENT_STATE
            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXS
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, 8'h3D, LAST_P)                     // ---

            `LOAD_IMM(8'hA2, 8'hA8)     // LDX #A8

            `SAVE_CURRENT_STATE
            DB = 8'h8A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXA
            `TEST(LAST_ADDR + 1, 8'hA8, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `SAVE_CURRENT_STATE
            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXS
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, 8'hA8, LAST_P)                     // ---

            `LOAD_IMM(8'hA2, 8'h00)     // LDX #00

            `SAVE_CURRENT_STATE
            DB = 8'h8A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAX
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            `SAVE_CURRENT_STATE
            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, LAST_Y, 8'h00, LAST_P)                     // ---

            $display("TYA [98]");

            `LOAD_IMM(8'hA0, 8'h61)     // LDY #61

            `SAVE_CURRENT_STATE
            DB = 8'h98; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXA
            `TEST(LAST_ADDR + 1, 8'h61, LAST_X, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `LOAD_IMM(8'hA0, 8'hBA)     // LDY #BA

            `SAVE_CURRENT_STATE
            DB = 8'h98; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXA
            `TEST(LAST_ADDR + 1, 8'hBA, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `LOAD_IMM(8'hA0, 8'h00)     // LDY #00

            `SAVE_CURRENT_STATE
            DB = 8'h98; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TAX
            `TEST(LAST_ADDR + 1, 8'h00, LAST_X, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ

            $display("TSX [BA]");

            `LOAD_IMM(8'hA2, 8'h3D)     // LDX #3D

            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXS

            `LOAD_IMM(8'hA2, 8'h00)     // LDX #00

            `SAVE_CURRENT_STATE
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TSX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h3D, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz

            `LOAD_IMM(8'hA2, 8'hA8)     // LDX #A8

            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXS

            `LOAD_IMM(8'hA2, 8'h00)     // LDX #00

            `SAVE_CURRENT_STATE
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TSX
            `TEST(LAST_ADDR + 1, LAST_A, 8'hA8, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz

            `LOAD_IMM(8'hA2, 8'h00)     // LDX #00

            DB = 8'h9A; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TXS

            `LOAD_IMM(8'hA2, 8'hA8)     // LDX #A8

            `SAVE_CURRENT_STATE
            DB = 8'hBA; CLK = 1; #5; CLK = 0; #5; CLK = 1; #5; CLK = 0; #5;         // TSX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
        end
    endtask

    task TEST_INx();
        begin
            RESET_IF_ERROR();
            $display("INX [E8]");

            `LOAD_IMM(8'hA2, 8'hFE)                 // LDX #FE

            DB = 8'hE8; CLK = 1; #5; CLK = 0; #5;   // INX
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hE8; CLK = 1; #5; CLK = 0; #5;   // INX
            `TEST(LAST_ADDR + 1, LAST_A, 8'hFF, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hE8; CLK = 1; #5; CLK = 0; #5;   // INX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;   // NOP
            `TEST(LAST_ADDR + 1, LAST_A, 8'h01, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            CLK = 1; #5; CLK = 0; #5;

            $display("INY [C8]");

            `LOAD_IMM(8'hA0, 8'hFE)                 // LDY #FE

            DB = 8'hC8; CLK = 1; #5; CLK = 0; #5;   // INY
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hC8; CLK = 1; #5; CLK = 0; #5;   // INY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'hFF, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hC8; CLK = 1; #5; CLK = 0; #5;   // INY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h00, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;   // NOP
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h01, LAST_S, LAST_P & 8'h7D)             // nz
            CLK = 1; #5; CLK = 0; #5;
        end
    endtask

    task TEST_DEx();
        begin
            RESET_IF_ERROR();
            $display("DEX [CA]");

            `LOAD_IMM(8'hA2, 8'h02)                 // LDX #02

            DB = 8'hCA; CLK = 1; #5; CLK = 0; #5;   // DEX
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hCA; CLK = 1; #5; CLK = 0; #5;   // DEX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h01, LAST_Y, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hCA; CLK = 1; #5; CLK = 0; #5;   // DEX
            `TEST(LAST_ADDR + 1, LAST_A, 8'h00, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;   // NOP
            `TEST(LAST_ADDR + 1, LAST_A, 8'hFF, LAST_Y, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            CLK = 1; #5; CLK = 0; #5;

            $display("DEY [88]");

            `LOAD_IMM(8'hA0, 8'h02)                 // LDY #02

            DB = 8'h88; CLK = 1; #5; CLK = 0; #5;   // DEY
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'h88; CLK = 1; #5; CLK = 0; #5;   // DEY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h01, LAST_S, LAST_P & 8'h7D)             // nz
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'h88; CLK = 1; #5; CLK = 0; #5;   // DEY
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'h00, LAST_S, (LAST_P & 8'h7D) | 8'h02)   // nZ
            `SAVE_CURRENT_STATE
            CLK = 1; #5; CLK = 0; #5;

            DB = 8'hEA; CLK = 1; #5; CLK = 0; #5;   // NOP
            `TEST(LAST_ADDR + 1, LAST_A, LAST_X, 8'hFF, LAST_S, (LAST_P & 8'h7D) | 8'h80)   // Nz
            CLK = 1; #5; CLK = 0; #5;
        end
    endtask

    task TEST_ORA_IMM();
        begin
            RESET_IF_ERROR();
            $display("ORA # [09]");

            `_TEST_ALU_IMM(8'h09, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);    // 00 | AA = AA (Nz)
            `_TEST_ALU_IMM(8'h09, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);    // 55 | AA = FF (Nz)
            `_TEST_ALU_IMM(8'h09, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);    // C3 | 55 = D7 (Nz)
            `_TEST_ALU_IMM(8'h09, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);    // 55 | 00 = 55 (nz)
            `_TEST_ALU_IMM(8'h09, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);    // 05 | A0 = A5 (Nz)
            `_TEST_ALU_IMM(8'h09, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);    // 00 | 00 = 00 (nZ)
        end
    endtask

    task TEST_AND_IMM();
        begin
            RESET_IF_ERROR();
            $display("AND # [29]");

            `_TEST_ALU_IMM(8'h29, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);    // FF & 55 = 55 (nz)
            `_TEST_ALU_IMM(8'h29, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);    // 55 & AA = 00 (nZ)
            `_TEST_ALU_IMM(8'h29, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);    // FF & F0 = F0 (Nz)
            `_TEST_ALU_IMM(8'h29, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);    // 0F & FF = 0F (nz)
            `_TEST_ALU_IMM(8'h29, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);    // 00 & 00 = 00 (nZ)
        end
    endtask

    task TEST_EOR_IMM();
        begin
            RESET_IF_ERROR();
            $display("EOR # [49]");

            `_TEST_ALU_IMM(8'h49, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);    // FF ^ 55 = AA (Nz)
            `_TEST_ALU_IMM(8'h49, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);    // 55 ^ AA = FF (Nz)
            `_TEST_ALU_IMM(8'h49, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);    // FF ^ F0 = 0F (nz)
            `_TEST_ALU_IMM(8'h49, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);    // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_IMM(8'h49, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);    // 00 ^ 00 = 00 (nZ)
        end
    endtask

    task TEST_ASL_A();
        begin
            RESET_IF_ERROR();
            $display("ASL A [0A]");

            `_TEST_SHIFT_IMM(8'h0A, 8'h50, 0, 8'hA0, 8'h7C, 8'h80);         // 50 << 1 = A0 (Nzc)
            `_TEST_SHIFT_IMM(8'h0A, 8'hA0, 0, 8'h40, 8'h7C, 8'h01);         // A0 << 1 = 40 (nzC)
            `_TEST_SHIFT_IMM(8'h0A, 8'h40, 0, 8'h80, 8'h7C, 8'h80);         // 40 << 1 = 80 (Nzc)
            `_TEST_SHIFT_IMM(8'h0A, 8'h80, 0, 8'h00, 8'h7C, 8'h03);         // 80 << 1 = 00 (nZC)
            `_TEST_SHIFT_IMM(8'h0A, 8'h00, 0, 8'h00, 8'h7C, 8'h02);         // 00 << 1 = 00 (nZc)
        end
    endtask

    task TEST_ROL_A();
        begin
            RESET_IF_ERROR();
            $display("ROL A [2A]");

            `_TEST_SHIFT_IMM(8'h2A, 8'h40, 0, 8'h80, 8'h7C, 8'h80);         // c 40 << 1 = 80 (Nzc)
            `_TEST_SHIFT_IMM(8'h2A, 8'h80, 0, 8'h00, 8'h7C, 8'h03);         // c 80 << 1 = 00 (nZC)
            `_TEST_SHIFT_IMM(8'h2A, 8'h00, 1, 8'h01, 8'h7C, 8'h00);         // C 00 << 1 = 01 (nzc)
            `_TEST_SHIFT_IMM(8'h2A, 8'h01, 0, 8'h02, 8'h7C, 8'h00);         // c 01 << 1 = 02 (nzc)
        end
    endtask

    task TEST_LSR_A();
        begin
            RESET_IF_ERROR();
            $display("LSR A [4A]");

            `_TEST_SHIFT_IMM(8'h4A, 8'h0A, 0, 8'h05, 8'h7C, 8'h00);         // 0A >> 1 = 05 (nzc)
            `_TEST_SHIFT_IMM(8'h4A, 8'h05, 0, 8'h02, 8'h7C, 8'h01);         // 05 >> 1 = 02 (nzC)
            `_TEST_SHIFT_IMM(8'h4A, 8'h02, 0, 8'h01, 8'h7C, 8'h00);         // 02 >> 1 = 01 (nzc)
            `_TEST_SHIFT_IMM(8'h4A, 8'h01, 0, 8'h00, 8'h7C, 8'h03);         // 01 >> 1 = 00 (nZC)
            `_TEST_SHIFT_IMM(8'h4A, 8'h00, 0, 8'h00, 8'h7C, 8'h02);         // 00 >> 1 = 00 (nZc)
        end
    endtask

    task TEST_ROR_A();
        begin
            RESET_IF_ERROR();
            $display("ROR A [6A]");

            `_TEST_SHIFT_IMM(8'h6A, 8'h02, 0, 8'h01, 8'h7C, 8'h00);         // c 02 >> 1 = 01 (nzc)
            `_TEST_SHIFT_IMM(8'h6A, 8'h01, 0, 8'h00, 8'h7C, 8'h03);         // c 01 >> 1 = 00 (nZC)
            `_TEST_SHIFT_IMM(8'h6A, 8'h00, 1, 8'h80, 8'h7C, 8'h80);         // C 00 >> 1 = 80 (Nzc)
            `_TEST_SHIFT_IMM(8'h6A, 8'h80, 0, 8'h40, 8'h7C, 8'h00);         // c 80 >> 1 = 40 (nzc)
        end
    endtask

    task TEST_CPx_IMM(input [7:0] LOAD, CMP, input [32 * 8 - 1:0] MESSAGE);
        begin
            RESET_IF_ERROR();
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
            RESET_IF_ERROR();
            $display("ADC # [69] (decimal)");

            `SET_FLAG_D(1);
            `_TEST_ALU_IMM(8'h69, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);    // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_IMM(8'h69, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);    // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_IMM(8'h69, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);    // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_IMM(8'h69, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);    // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_IMM(8'h69, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);    // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_IMM(8'h69, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);    // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_IMM(8'h69, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);    // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_IMM(8'h69, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);    // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_IMM(8'h69, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);    // 0 + FF + 88 = ED (NvzC)

            $display("ADC # [69]");

            `SET_FLAG_D(0);
            `_TEST_ALU_IMM(8'h69, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);    // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_IMM(8'h69, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);    // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_IMM(8'h69, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);    // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_IMM(8'h69, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);    // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_IMM(8'h69, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);    // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_IMM(8'h69, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);    // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_IMM(8'h69, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);    // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_IMM(8'h69, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);    // 0 + FF + FF = FE (NvzC)
        end
    endtask

    task TEST_SBC_IMM();
        begin
            RESET_IF_ERROR();
            $display("SBC # [E9] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_IMM(8'hE9, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_IMM(8'hE9, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_IMM(8'hE9, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_IMM(8'hE9, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_IMM(8'hE9, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_IMM(8'hE9, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_IMM(8'hE9, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_IMM(8'hE9, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            $display("SBC # [E9]");

            `SET_FLAG_D(0)
            `_TEST_ALU_IMM(8'hE9, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_IMM(8'hE9, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_IMM(8'hE9, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_IMM(8'hE9, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_IMM(8'hE9, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_IMM(8'hE9, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
        end
    endtask

    task TEST_SBX_IMM();
        begin
            RESET_IF_ERROR();
            $display("* SBX # [CB]");

            `_TEST_SBX(8'h33, 8'h55, 8'h05, 8'h01);     // nzC
            `_TEST_SBX(8'h33, 8'h55, 8'h11, 8'h03);     // nZC
            `_TEST_SBX(8'h33, 8'h55, 8'h20, 8'h80);     // Nzc
            `_TEST_SBX(8'h33, 8'h55, 8'hB8, 8'h00);     // nzc
            `_TEST_SBX(8'hFA, 8'hD3, 8'h05, 8'h81);     // NzC
            `_TEST_SBX(8'hFA, 8'hD3, 8'hE4, 8'h80);     // Nzc
            `_TEST_SBX(8'hFA, 8'hD3, 8'h56, 8'h01);     // nzC
        end
    endtask

    task TEST_LDx_ZPG();
        begin
            RESET_IF_ERROR();
            $display("LDA zpg [A5]");

            `_TEST_LOAD_ZPG(8'hA5, 8'h3F, 0, 8'h00);  // nz
            `_TEST_LOAD_ZPG(8'hA5, 8'hF3, 0, 8'h80);  // Nz
            `_TEST_LOAD_ZPG(8'hA5, 8'h00, 0, 8'h02);  // nZ

            $display("LDX zpg [A6]");

            `_TEST_LOAD_ZPG(8'hA6, 8'h33, 1, 8'h00);  // nz
            `_TEST_LOAD_ZPG(8'hA6, 8'hBF, 1, 8'h80);  // Nz
            `_TEST_LOAD_ZPG(8'hA6, 8'h00, 1, 8'h02);  // nZ

            $display("LDY zpg [A4]");

            `_TEST_LOAD_ZPG(8'hA4, 8'h1F, 2, 8'h00);  // nz
            `_TEST_LOAD_ZPG(8'hA4, 8'hEA, 2, 8'h80);  // Nz
            `_TEST_LOAD_ZPG(8'hA4, 8'h00, 2, 8'h02);  // nZ

            $display("* LAX zpg [A7]");

            `_TEST_LOAD_ZPG(8'hA7, 8'h44, 3, 8'h00);  // nz
            `_TEST_LOAD_ZPG(8'hA7, 8'hCD, 3, 8'h80);  // Nz
            `_TEST_LOAD_ZPG(8'hA7, 8'h00, 3, 8'h02);  // nZ
        end
    endtask

    task TEST_ORA_ZPG();
        begin
            RESET_IF_ERROR();
            $display("ORA zpg [05]");

            `_TEST_ALU_ZPG(8'h05, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_ZPG(8'h05, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_ZPG(8'h05, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_ZPG(8'h05, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_ZPG(8'h05, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_ZPG(8'h05, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)
        end
    endtask

    task TEST_AND_ZPG();
        begin
            RESET_IF_ERROR();
            $display("AND zpg [25]");

            `_TEST_ALU_ZPG(8'h25, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_ZPG(8'h25, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_ZPG(8'h25, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_ZPG(8'h25, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_ZPG(8'h25, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)
        end
    endtask

    task TEST_EOR_ZPG();
        begin
            RESET_IF_ERROR();
            $display("EOR zpg [45]");

            `_TEST_ALU_ZPG(8'h45, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_ZPG(8'h45, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_ZPG(8'h45, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_ZPG(8'h45, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_ZPG(8'h45, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)
        end
    endtask

    task TEST_CPx_ZPG();
        begin
            RESET_IF_ERROR();
            $display("CMP zpg [C5]");

            `_TEST_CMP_ZPG(8'hC5, 8'hA9, 8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ZPG(8'hC5, 8'hA9, 8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ZPG(8'hC5, 8'hA9, 8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ZPG(8'hC5, 8'hA9, 8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ZPG(8'hC5, 8'hA9, 8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ZPG(8'hC5, 8'hA9, 8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ZPG(8'hC5, 8'hA9, 8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ZPG(8'hC5, 8'hA9, 8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)

            $display("CPX zpg [E4]");

            `_TEST_CMP_ZPG(8'hE4, 8'hA2, 8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ZPG(8'hE4, 8'hA2, 8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ZPG(8'hE4, 8'hA2, 8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ZPG(8'hE4, 8'hA2, 8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ZPG(8'hE4, 8'hA2, 8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ZPG(8'hE4, 8'hA2, 8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ZPG(8'hE4, 8'hA2, 8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ZPG(8'hE4, 8'hA2, 8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)

            $display("CPY zpg [C4]");

            `_TEST_CMP_ZPG(8'hC4, 8'hA0, 8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ZPG(8'hC4, 8'hA0, 8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ZPG(8'hC4, 8'hA0, 8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ZPG(8'hC4, 8'hA0, 8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ZPG(8'hC4, 8'hA0, 8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ZPG(8'hC4, 8'hA0, 8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ZPG(8'hC4, 8'hA0, 8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ZPG(8'hC4, 8'hA0, 8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)
        end
    endtask

    task TEST_ADC_ZPG();
        begin
            RESET_IF_ERROR();
            $display("ADC zpg [65] (decimal)");

            `SET_FLAG_D(1);
            `_TEST_ALU_ZPG(8'h65, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_ZPG(8'h65, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_ZPG(8'h65, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_ZPG(8'h65, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_ZPG(8'h65, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_ZPG(8'h65, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_ZPG(8'h65, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_ZPG(8'h65, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_ZPG(8'h65, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            $display("ADC zpg [65]");

            `SET_FLAG_D(0);
            `_TEST_ALU_ZPG(8'h65, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_ZPG(8'h65, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_ZPG(8'h65, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_ZPG(8'h65, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_ZPG(8'h65, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_ZPG(8'h65, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_ZPG(8'h65, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_ZPG(8'h65, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)
        end
    endtask

    task TEST_SBC_ZPG();
        begin
            RESET_IF_ERROR();
            $display("SBC zpg [E5] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_ZPG(8'hE5, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_ZPG(8'hE5, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_ZPG(8'hE5, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_ZPG(8'hE5, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_ZPG(8'hE5, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_ZPG(8'hE5, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_ZPG(8'hE5, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_ZPG(8'hE5, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            $display("SBC zpg [E5]");

            `SET_FLAG_D(0)
            `_TEST_ALU_ZPG(8'hE5, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_ZPG(8'hE5, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_ZPG(8'hE5, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_ZPG(8'hE5, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_ZPG(8'hE5, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_ZPG(8'hE5, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
        end
    endtask

    task TEST_BIT_ZPG();
        begin
            RESET_IF_ERROR();
            $display("BIT zpg [24]");

            `_TEST_ALU_ZPG(8'h24, 8'h55, 8'hF0, 0, LAST_A, 8'h3D, 8'hC0);  // NVz
            `_TEST_ALU_ZPG(8'h24, 8'h55, 8'h0F, 0, LAST_A, 8'h3D, 8'h00);  // nvz
            `_TEST_ALU_ZPG(8'h24, 8'h55, 8'hAA, 0, LAST_A, 8'h3D, 8'h82);  // NvZ
            `_TEST_ALU_ZPG(8'h24, 8'h55, 8'h55, 0, LAST_A, 8'h3D, 8'h40);  // nVz
        end
    endtask

    task TEST_STx_ZPG();
        begin
            RESET_IF_ERROR();
            $display("STA zpg [85]");

            `_TEST_STORE_ZPG(8'h85, 8'hA9);
            `_TEST_STORE_ZPG(8'h85, 8'hA9);
            `_TEST_STORE_ZPG(8'h85, 8'hA9);

            $display("STX zpg [86]");

            `_TEST_STORE_ZPG(8'h86, 8'hA2);
            `_TEST_STORE_ZPG(8'h86, 8'hA2);
            `_TEST_STORE_ZPG(8'h86, 8'hA2);

            $display("STY zpg [84]");

            `_TEST_STORE_ZPG(8'h84, 8'hA0);
            `_TEST_STORE_ZPG(8'h84, 8'hA0);
            `_TEST_STORE_ZPG(8'h84, 8'hA0);

            $display("* SAX zpg [87]");

            `_TEST_STORE_ZPG(8'h87, 8'hA9);
            `_TEST_STORE_ZPG(8'h87, 8'hA9);
            `_TEST_STORE_ZPG(8'h87, 8'hA9);
        end
    endtask

    task TEST_ASL_ZPG();
        begin
            RESET_IF_ERROR();
            $display("ASL zpg [06]");

            `_TEST_ALU_RMW_ZPG(8'h06, 8'h50, 0, 8'hA0, 8'h7C, 8'h80);     // 50 << 1 = A0 (Nzc)
            `_TEST_ALU_RMW_ZPG(8'h06, 8'hA0, 0, 8'h40, 8'h7C, 8'h01);     // A0 << 1 = 40 (nzC)
            `_TEST_ALU_RMW_ZPG(8'h06, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ZPG(8'h06, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ZPG(8'h06, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 << 1 = 00 (nZc)
        end
    endtask

    task TEST_ROL_ZPG();
        begin
            RESET_IF_ERROR();
            $display("ROL zpg [26]");

            `_TEST_ALU_RMW_ZPG(8'h26, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // c 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ZPG(8'h26, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // c 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ZPG(8'h26, 8'h00, 1, 8'h01, 8'h7C, 8'h00);     // C 00 << 1 = 01 (nzc)
            `_TEST_ALU_RMW_ZPG(8'h26, 8'h01, 0, 8'h02, 8'h7C, 8'h00);     // c 01 << 1 = 02 (nzc)
        end
    endtask

    task TEST_LSR_ZPG();
        begin
            RESET_IF_ERROR();
            $display("LSR zpg [46]");

            `_TEST_ALU_RMW_ZPG(8'h46, 8'h0A, 0, 8'h05, 8'h7C, 8'h00);     // 0A >> 1 = 05 (nzc)
            `_TEST_ALU_RMW_ZPG(8'h46, 8'h05, 0, 8'h02, 8'h7C, 8'h01);     // 05 >> 1 = 02 (nzC)
            `_TEST_ALU_RMW_ZPG(8'h46, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ZPG(8'h46, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ZPG(8'h46, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 >> 1 = 00 (nZc)
        end
    endtask

    task TEST_ROR_ZPG();
        begin
            RESET_IF_ERROR();
            $display("ROR zpg [66]");

            `_TEST_ALU_RMW_ZPG(8'h66, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // c 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ZPG(8'h66, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // c 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ZPG(8'h66, 8'h00, 1, 8'h80, 8'h7C, 8'h80);     // C 00 >> 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ZPG(8'h66, 8'h80, 0, 8'h40, 8'h7C, 8'h00);     // c 80 >> 1 = 40 (nzc)
        end
    endtask

    task TEST_DEC_ZPG();
        begin
            RESET_IF_ERROR();
            $display("DEC zpg [C6]");

            `_TEST_ALU_RMW_ZPG(8'hC6, 8'h02, 0, 8'h01, 8'h7D, 8'h00);     // 02 - 1 = 01 (nz)
            `_TEST_ALU_RMW_ZPG(8'hC6, 8'h01, 0, 8'h00, 8'h7D, 8'h02);     // 01 - 1 = 00 (nZ)
            `_TEST_ALU_RMW_ZPG(8'hC6, 8'h00, 0, 8'hFF, 8'h7D, 8'h80);     // 00 - 1 = FF (Nz)

            $display("* DCP zpg [C7]");

            `LOAD_IMM(8'hA9, 8'h42);
            `_TEST_ALU_RMW_ZPG(8'hC7, 8'h48, 0, 8'h47, 8'h7C, 8'h80);     // 42 - 47 (Nzc)
            `LOAD_IMM(8'hA9, 8'h33);
            `_TEST_ALU_RMW_ZPG(8'hC7, 8'h34, 0, 8'h33, 8'h7C, 8'h03);     // 33 - 33 (nZC)
            `LOAD_IMM(8'hA9, 8'h2B);
            `_TEST_ALU_RMW_ZPG(8'hC7, 8'h16, 0, 8'h15, 8'h7C, 8'h01);     // 2B - 15 (nzC)
            `LOAD_IMM(8'hA9, 8'hCD);
            `_TEST_ALU_RMW_ZPG(8'hC7, 8'h02, 0, 8'h01, 8'h7C, 8'h81);     // CD - 01 (NzC)
        end
    endtask

    task TEST_INC_ZPG();
        begin
            RESET_IF_ERROR();
            $display("INC zpg [E6]");

            `_TEST_ALU_RMW_ZPG(8'hE6, 8'hFE, 0, 8'hFF, 8'h7D, 8'h80);     // FE + 1 = FF (Nz)
            `_TEST_ALU_RMW_ZPG(8'hE6, 8'hFF, 0, 8'h00, 8'h7D, 8'h02);     // FF + 1 = 00 (nZ)
            `_TEST_ALU_RMW_ZPG(8'hE6, 8'h00, 0, 8'h01, 8'h7D, 8'h00);     // 00 + 1 = 01 (nz)
        end
    endtask

    task TEST_BIT_ABS();
        begin
            RESET_IF_ERROR();
            $display("BIT abs [2C]");

            `_TEST_ALU_ABS(8'h2C, 8'h55, 8'hF0, 0, LAST_A, 8'h3D, 8'hC0);  // NVz
            `_TEST_ALU_ABS(8'h2C, 8'h55, 8'h0F, 0, LAST_A, 8'h3D, 8'h00);  // nvz
            `_TEST_ALU_ABS(8'h2C, 8'h55, 8'hAA, 0, LAST_A, 8'h3D, 8'h82);  // NvZ
            `_TEST_ALU_ABS(8'h2C, 8'h55, 8'h55, 0, LAST_A, 8'h3D, 8'h40);  // nVz
        end
    endtask

    task TEST_ORA_ABS();
        begin
            RESET_IF_ERROR();
            $display("ORA abs [0D]");

            `_TEST_ALU_ABS(8'h0D, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_ABS(8'h0D, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_ABS(8'h0D, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_ABS(8'h0D, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_ABS(8'h0D, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_ABS(8'h0D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)
        end
    endtask

    task TEST_AND_ABS();
        begin
            RESET_IF_ERROR();
            $display("AND abs [2D]");

            `_TEST_ALU_ABS(8'h2D, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_ABS(8'h2D, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_ABS(8'h2D, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_ABS(8'h2D, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_ABS(8'h2D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)
        end
    endtask

    task TEST_EOR_ABS();
        begin
            RESET_IF_ERROR();
            $display("EOR abs [4D]");

            `_TEST_ALU_ABS(8'h4D, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_ABS(8'h4D, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_ABS(8'h4D, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_ABS(8'h4D, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_ABS(8'h4D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)
        end
    endtask

    task TEST_ADC_ABS();
        begin
            RESET_IF_ERROR();
            $display("ADC abs [6D] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_ABS(8'h6D, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_ABS(8'h6D, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_ABS(8'h6D, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_ABS(8'h6D, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_ABS(8'h6D, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_ABS(8'h6D, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_ABS(8'h6D, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_ABS(8'h6D, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_ABS(8'h6D, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            $display("ADC abs [6D]");

            `SET_FLAG_D(0)
            `_TEST_ALU_ABS(8'h6D, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_ABS(8'h6D, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_ABS(8'h6D, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_ABS(8'h6D, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_ABS(8'h6D, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_ABS(8'h6D, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_ABS(8'h6D, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_ABS(8'h6D, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)
        end
    endtask

    task TEST_STx_ABS();
        begin
            RESET_IF_ERROR();
            $display("STA abs [8D]");

            `_TEST_STORE_ABS(8'h8D, 8'hA9);
            `_TEST_STORE_ABS(8'h8D, 8'hA9);
            `_TEST_STORE_ABS(8'h8D, 8'hA9);

            $display("STX abs [8E]");

            `_TEST_STORE_ABS(8'h8E, 8'hA2);
            `_TEST_STORE_ABS(8'h8E, 8'hA2);
            `_TEST_STORE_ABS(8'h8E, 8'hA2);

            $display("STY abs [8C]");

            `_TEST_STORE_ABS(8'h8C, 8'hA0);
            `_TEST_STORE_ABS(8'h8C, 8'hA0);
            `_TEST_STORE_ABS(8'h8C, 8'hA0);

            $display("* SAX abs [8F]");

            `_TEST_STORE_ABS(8'h8F, 8'hA9);
            `_TEST_STORE_ABS(8'h8F, 8'hA9);
            `_TEST_STORE_ABS(8'h8F, 8'hA9);
        end
    endtask

    task TEST_LDx_ABS();
        begin
            RESET_IF_ERROR();
            $display("LDA abs [AD]");

            `_TEST_LOAD_ABS(8'hAD, 8'h3F, 0, 8'h00);  // nz
            `_TEST_LOAD_ABS(8'hAD, 8'hF3, 0, 8'h80);  // Nz
            `_TEST_LOAD_ABS(8'hAD, 8'h00, 0, 8'h02);  // nZ

            $display("LDX abs [AE]");

            `_TEST_LOAD_ABS(8'hAE, 8'h33, 1, 8'h00);  // nz
            `_TEST_LOAD_ABS(8'hAE, 8'hBF, 1, 8'h80);  // Nz
            `_TEST_LOAD_ABS(8'hAE, 8'h00, 1, 8'h02);  // nZ

            $display("LDY abs [AC]");

            `_TEST_LOAD_ABS(8'hAC, 8'h1F, 2, 8'h00);  // nz
            `_TEST_LOAD_ABS(8'hAC, 8'hEA, 2, 8'h80);  // Nz
            `_TEST_LOAD_ABS(8'hAC, 8'h00, 2, 8'h02);  // nZ

            $display("* LAX abs [AF]");

            `_TEST_LOAD_ABS(8'hAF, 8'h44, 3, 8'h00);  // nz
            `_TEST_LOAD_ABS(8'hAF, 8'hCD, 3, 8'h80);  // Nz
            `_TEST_LOAD_ABS(8'hAF, 8'h00, 3, 8'h02);  // nZ
        end
    endtask

    task TEST_CPx_ABS();
        begin
            RESET_IF_ERROR();
            $display("CMP abs [CD]");

            `_TEST_CMP_ABS(8'hCD, 8'hA9, 8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ABS(8'hCD, 8'hA9, 8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ABS(8'hCD, 8'hA9, 8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ABS(8'hCD, 8'hA9, 8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ABS(8'hCD, 8'hA9, 8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ABS(8'hCD, 8'hA9, 8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ABS(8'hCD, 8'hA9, 8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ABS(8'hCD, 8'hA9, 8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)

            $display("CPX abs [EC]");

            `_TEST_CMP_ABS(8'hEC, 8'hA2, 8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ABS(8'hEC, 8'hA2, 8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ABS(8'hEC, 8'hA2, 8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ABS(8'hEC, 8'hA2, 8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ABS(8'hEC, 8'hA2, 8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ABS(8'hEC, 8'hA2, 8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ABS(8'hEC, 8'hA2, 8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ABS(8'hEC, 8'hA2, 8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)

            $display("CPY abs [CC]");

            `_TEST_CMP_ABS(8'hCC, 8'hA0, 8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ABS(8'hCC, 8'hA0, 8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ABS(8'hCC, 8'hA0, 8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ABS(8'hCC, 8'hA0, 8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ABS(8'hCC, 8'hA0, 8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ABS(8'hCC, 8'hA0, 8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ABS(8'hCC, 8'hA0, 8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ABS(8'hCC, 8'hA0, 8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)
        end
    endtask

    task TEST_SBC_ABS();
        begin
            RESET_IF_ERROR();
            $display("SBC abs [ED] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_ABS(8'hED, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_ABS(8'hED, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_ABS(8'hED, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_ABS(8'hED, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_ABS(8'hED, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_ABS(8'hED, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_ABS(8'hED, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_ABS(8'hED, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            $display("SBC abs [ED]");

            `SET_FLAG_D(0)
            `_TEST_ALU_ABS(8'hED, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_ABS(8'hED, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_ABS(8'hED, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_ABS(8'hED, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_ABS(8'hED, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_ABS(8'hED, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
        end
    endtask

    task TEST_ASL_ABS();
        begin
            RESET_IF_ERROR();
            $display("ASL abs [0E]");

            `_TEST_ALU_RMW_ABS(8'h0E, 8'h50, 0, 8'hA0, 8'h7C, 8'h80);     // 50 << 1 = A0 (Nzc)
            `_TEST_ALU_RMW_ABS(8'h0E, 8'hA0, 0, 8'h40, 8'h7C, 8'h01);     // A0 << 1 = 40 (nzC)
            `_TEST_ALU_RMW_ABS(8'h0E, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABS(8'h0E, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABS(8'h0E, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 << 1 = 00 (nZc)
        end
    endtask

    task TEST_ROL_ABS();
        begin
            RESET_IF_ERROR();
            $display("ROL abs [2E]");

            `_TEST_ALU_RMW_ABS(8'h2E, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // c 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABS(8'h2E, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // c 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABS(8'h2E, 8'h00, 1, 8'h01, 8'h7C, 8'h00);     // C 00 << 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABS(8'h2E, 8'h01, 0, 8'h02, 8'h7C, 8'h00);     // c 01 << 1 = 02 (nzc)
        end
    endtask

    task TEST_LSR_ABS();
        begin
            RESET_IF_ERROR();
            $display("LSR abs [4E]");

            `_TEST_ALU_RMW_ABS(8'h4E, 8'h0A, 0, 8'h05, 8'h7C, 8'h00);     // 0A >> 1 = 05 (nzc)
            `_TEST_ALU_RMW_ABS(8'h4E, 8'h05, 0, 8'h02, 8'h7C, 8'h01);     // 05 >> 1 = 02 (nzC)
            `_TEST_ALU_RMW_ABS(8'h4E, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABS(8'h4E, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABS(8'h4E, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 >> 1 = 00 (nZc)
        end
    endtask

    task TEST_ROR_ABS();
        begin
            RESET_IF_ERROR();
            $display("ROR abs [6E]");

            `_TEST_ALU_RMW_ABS(8'h6E, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // c 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABS(8'h6E, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // c 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABS(8'h6E, 8'h00, 1, 8'h80, 8'h7C, 8'h80);     // C 00 >> 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABS(8'h6E, 8'h80, 0, 8'h40, 8'h7C, 8'h00);     // c 80 >> 1 = 40 (nzc)
        end
    endtask

    task TEST_DEC_ABS();
        begin
            RESET_IF_ERROR();
            $display("DEC abs [CE]");

            `_TEST_ALU_RMW_ABS(8'hCE, 8'h02, 0, 8'h01, 8'h7D, 8'h00);     // 02 - 1 = 01 (nz)
            `_TEST_ALU_RMW_ABS(8'hCE, 8'h01, 0, 8'h00, 8'h7D, 8'h02);     // 01 - 1 = 00 (nZ)
            `_TEST_ALU_RMW_ABS(8'hCE, 8'h00, 0, 8'hFF, 8'h7D, 8'h80);     // 00 - 1 = FF (Nz)

            $display("* DCP abs [CF]");

            `LOAD_IMM(8'hA9, 8'h42);
            `_TEST_ALU_RMW_ABS(8'hCF, 8'h48, 0, 8'h47, 8'h7C, 8'h80);     // 42 - 47 (Nzc)
            `LOAD_IMM(8'hA9, 8'h33);
            `_TEST_ALU_RMW_ABS(8'hCF, 8'h34, 0, 8'h33, 8'h7C, 8'h03);     // 33 - 33 (nZC)
            `LOAD_IMM(8'hA9, 8'h2B);
            `_TEST_ALU_RMW_ABS(8'hCF, 8'h16, 0, 8'h15, 8'h7C, 8'h01);     // 2B - 15 (nzC)
            `LOAD_IMM(8'hA9, 8'hCD);
            `_TEST_ALU_RMW_ABS(8'hCF, 8'h02, 0, 8'h01, 8'h7C, 8'h81);     // CD - 01 (NzC)
        end
    endtask

    task TEST_INC_ABS();
        begin
            RESET_IF_ERROR();
            $display("INC abs [EE]");

            `_TEST_ALU_RMW_ABS(8'hEE, 8'hFE, 0, 8'hFF, 8'h7D, 8'h80);     // FE + 1 = FF (Nz)
            `_TEST_ALU_RMW_ABS(8'hEE, 8'hFF, 0, 8'h00, 8'h7D, 8'h02);     // FF + 1 = 00 (nZ)
            `_TEST_ALU_RMW_ABS(8'hEE, 8'h00, 0, 8'h01, 8'h7D, 8'h00);     // 00 + 1 = 01 (nz)
        end
    endtask

    task TEST_ORA_ZPX();
        begin
            RESET_IF_ERROR();
            $display("ORA zpg,X [15]");

            `_TEST_ALU_ZPX(8'h15, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_ZPX(8'h15, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_ZPX(8'h15, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_ZPX(8'h15, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_ZPX(8'h15, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_ZPX(8'h15, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)
        end
    endtask

    task TEST_AND_ZPX();
        begin
            RESET_IF_ERROR();
            $display("AND zpg,X [35]");

            `_TEST_ALU_ZPX(8'h35, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_ZPX(8'h35, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_ZPX(8'h35, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_ZPX(8'h35, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_ZPX(8'h35, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)
        end
    endtask

    task TEST_EOR_ZPX();
        begin
            RESET_IF_ERROR();
            $display("EOR zpg,X [55]");

            `_TEST_ALU_ZPX(8'h55, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_ZPX(8'h55, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_ZPX(8'h55, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_ZPX(8'h55, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_ZPX(8'h55, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)
        end
    endtask

    task TEST_ADC_ZPX();
        begin
            RESET_IF_ERROR();
            $display("ADC zpg,X [75] (decimal)");

            `SET_FLAG_D(1);
            `_TEST_ALU_ZPX(8'h75, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_ZPX(8'h75, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_ZPX(8'h75, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_ZPX(8'h75, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_ZPX(8'h75, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_ZPX(8'h75, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_ZPX(8'h75, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_ZPX(8'h75, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_ZPX(8'h75, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            $display("ADC zpg,X [75]");

            `SET_FLAG_D(0);
            `_TEST_ALU_ZPX(8'h75, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_ZPX(8'h75, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_ZPX(8'h75, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_ZPX(8'h75, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_ZPX(8'h75, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_ZPX(8'h75, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_ZPX(8'h75, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_ZPX(8'h75, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)
        end
    endtask

    task TEST_STx_ZPX();
        begin
            RESET_IF_ERROR();
            $display("STA zpg,X [95]");

            `_TEST_STORE_ZPX(8'h95, 8'hA9, 8'hA2);
            `_TEST_STORE_ZPX(8'h95, 8'hA9, 8'hA2);
            `_TEST_STORE_ZPX(8'h95, 8'hA9, 8'hA2);

            $display("STX zpg,Y [96]");

            `_TEST_STORE_ZPX(8'h96, 8'hA2, 8'hA0);
            `_TEST_STORE_ZPX(8'h96, 8'hA2, 8'hA0);
            `_TEST_STORE_ZPX(8'h96, 8'hA2, 8'hA0);

            $display("STY zpg,X [94]");

            `_TEST_STORE_ZPX(8'h94, 8'hA0, 8'hA2);
            `_TEST_STORE_ZPX(8'h94, 8'hA0, 8'hA2);
            `_TEST_STORE_ZPX(8'h94, 8'hA0, 8'hA2);

            $display("* SAX zpg,Y [97]");

            `_TEST_STORE_ZPX(8'h97, 8'hA9, 8'hA0);
            `_TEST_STORE_ZPX(8'h97, 8'hA9, 8'hA0);
            `_TEST_STORE_ZPX(8'h97, 8'hA9, 8'hA0);
        end
    endtask

    task TEST_LDx_ZPX();
        begin
            RESET_IF_ERROR();
            $display("LDA zpg,X [B5]");

            `_TEST_LOAD_ZPX(8'hB5, 8'hA2, 8'h3F, 0, 8'h00);  // nz
            `_TEST_LOAD_ZPX(8'hB5, 8'hA2, 8'hF3, 0, 8'h80);  // Nz
            `_TEST_LOAD_ZPX(8'hB5, 8'hA2, 8'h00, 0, 8'h02);  // nZ

            $display("LDX zpg,Y [B6]");

            `_TEST_LOAD_ZPX(8'hB6, 8'hA0, 8'h33, 1, 8'h00);  // nz
            `_TEST_LOAD_ZPX(8'hB6, 8'hA0, 8'hBF, 1, 8'h80);  // Nz
            `_TEST_LOAD_ZPX(8'hB6, 8'hA0, 8'h00, 1, 8'h02);  // nZ

            $display("LDY zpg,X [B4]");

            `_TEST_LOAD_ZPX(8'hB4, 8'hA2, 8'h1F, 2, 8'h00);  // nz
            `_TEST_LOAD_ZPX(8'hB4, 8'hA2, 8'hEA, 2, 8'h80);  // Nz
            `_TEST_LOAD_ZPX(8'hB4, 8'hA2, 8'h00, 2, 8'h02);  // nZ

            $display("* LAX zpg,Y [B7]");

            `_TEST_LOAD_ZPX(8'hB7, 8'hA0, 8'h44, 3, 8'h00);  // nz
            `_TEST_LOAD_ZPX(8'hB7, 8'hA0, 8'hCD, 3, 8'h80);  // Nz
            `_TEST_LOAD_ZPX(8'hB7, 8'hA0, 8'h00, 3, 8'h02);  // nZ
        end
    endtask

    task TEST_CMP_ZPX();
        begin
            RESET_IF_ERROR();
            $display("CMP zpg,X [D5]");

            `_TEST_CMP_ZPX(8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ZPX(8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ZPX(8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ZPX(8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ZPX(8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ZPX(8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ZPX(8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ZPX(8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)
        end
    endtask

    task TEST_SBC_ZPX();
        begin
            RESET_IF_ERROR();
            $display("SBC zpg,X [F5] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_ZPX(8'hF5, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_ZPX(8'hF5, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_ZPX(8'hF5, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_ZPX(8'hF5, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_ZPX(8'hF5, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_ZPX(8'hF5, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_ZPX(8'hF5, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_ZPX(8'hF5, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            $display("SBC zpg,X [F5]");

            `SET_FLAG_D(0)
            `_TEST_ALU_ZPX(8'hF5, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_ZPX(8'hF5, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_ZPX(8'hF5, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_ZPX(8'hF5, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_ZPX(8'hF5, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_ZPX(8'hF5, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
        end
    endtask

    task TEST_ASL_ZPX();
        begin
            RESET_IF_ERROR();
            $display("ASL zpg,X [16]");

            `_TEST_ALU_RMW_ZPX(8'h16, 8'h50, 0, 8'hA0, 8'h7C, 8'h80);     // 50 << 1 = A0 (Nzc)
            `_TEST_ALU_RMW_ZPX(8'h16, 8'hA0, 0, 8'h40, 8'h7C, 8'h01);     // A0 << 1 = 40 (nzC)
            `_TEST_ALU_RMW_ZPX(8'h16, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ZPX(8'h16, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ZPX(8'h16, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 << 1 = 00 (nZc)
        end
    endtask

    task TEST_ROL_ZPX();
        begin
            RESET_IF_ERROR();
            $display("ROL zpg,X [36]");

            `_TEST_ALU_RMW_ZPX(8'h36, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // c 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ZPX(8'h36, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // c 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ZPX(8'h36, 8'h00, 1, 8'h01, 8'h7C, 8'h00);     // C 00 << 1 = 01 (nzc)
            `_TEST_ALU_RMW_ZPX(8'h36, 8'h01, 0, 8'h02, 8'h7C, 8'h00);     // c 01 << 1 = 02 (nzc)
        end
    endtask

    task TEST_LSR_ZPX();
        begin
            RESET_IF_ERROR();
            $display("LSR zpg,X [56]");

            `_TEST_ALU_RMW_ZPX(8'h56, 8'h0A, 0, 8'h05, 8'h7C, 8'h00);     // 0A >> 1 = 05 (nzc)
            `_TEST_ALU_RMW_ZPX(8'h56, 8'h05, 0, 8'h02, 8'h7C, 8'h01);     // 05 >> 1 = 02 (nzC)
            `_TEST_ALU_RMW_ZPX(8'h56, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ZPX(8'h56, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ZPX(8'h56, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 >> 1 = 00 (nZc)
        end
    endtask

    task TEST_ROR_ZPX();
        begin
            RESET_IF_ERROR();
            $display("ROR zpg,X [76]");

            `_TEST_ALU_RMW_ZPX(8'h76, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // c 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ZPX(8'h76, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // c 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ZPX(8'h76, 8'h00, 1, 8'h80, 8'h7C, 8'h80);     // C 00 >> 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ZPX(8'h76, 8'h80, 0, 8'h40, 8'h7C, 8'h00);     // c 80 >> 1 = 40 (nzc)
        end
    endtask

    task TEST_DEC_ZPX();
        begin
            RESET_IF_ERROR();
            $display("DEC zpg,X [D6]");

            `_TEST_ALU_RMW_ZPX(8'hD6, 8'h02, 0, 8'h01, 8'h7D, 8'h00);     // 02 - 1 = 01 (nz)
            `_TEST_ALU_RMW_ZPX(8'hD6, 8'h01, 0, 8'h00, 8'h7D, 8'h02);     // 01 - 1 = 00 (nZ)
            `_TEST_ALU_RMW_ZPX(8'hD6, 8'h00, 0, 8'hFF, 8'h7D, 8'h80);     // 00 - 1 = FF (Nz)

            $display("* DCP zpg,X [D7]");

            `LOAD_IMM(8'hA9, 8'h42);
            `_TEST_ALU_RMW_ZPX(8'hD7, 8'h48, 0, 8'h47, 8'h7C, 8'h80);     // 42 - 47 (Nzc)
            `LOAD_IMM(8'hA9, 8'h33);
            `_TEST_ALU_RMW_ZPX(8'hD7, 8'h34, 0, 8'h33, 8'h7C, 8'h03);     // 33 - 33 (nZC)
            `LOAD_IMM(8'hA9, 8'h2B);
            `_TEST_ALU_RMW_ZPX(8'hD7, 8'h16, 0, 8'h15, 8'h7C, 8'h01);     // 2B - 15 (nzC)
            `LOAD_IMM(8'hA9, 8'hCD);
            `_TEST_ALU_RMW_ZPX(8'hD7, 8'h02, 0, 8'h01, 8'h7C, 8'h81);     // CD - 01 (NzC)
        end
    endtask

    task TEST_INC_ZPX();
        begin
            RESET_IF_ERROR();
            $display("INC zpg,X [F6]");

            `_TEST_ALU_RMW_ZPX(8'hF6, 8'hFE, 0, 8'hFF, 8'h7D, 8'h80);     // FE + 1 = FF (Nz)
            `_TEST_ALU_RMW_ZPX(8'hF6, 8'hFF, 0, 8'h00, 8'h7D, 8'h02);     // FF + 1 = 00 (nZ)
            `_TEST_ALU_RMW_ZPX(8'hF6, 8'h00, 0, 8'h01, 8'h7D, 8'h00);     // 00 + 1 = 01 (nz)
        end
    endtask

    task TEST_ORA_INDX();
        begin
            RESET_IF_ERROR();
            $display("ORA (ind,X) [01]");

            `_TEST_ALU_INDX(8'h01, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_INDX(8'h01, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_INDX(8'h01, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_INDX(8'h01, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_INDX(8'h01, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_INDX(8'h01, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)
        end
    endtask

    task TEST_AND_INDX();
        begin
            RESET_IF_ERROR();
            $display("AND (ind,X) [21]");

            `_TEST_ALU_INDX(8'h21, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_INDX(8'h21, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_INDX(8'h21, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_INDX(8'h21, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_INDX(8'h21, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)
        end
    endtask

    task TEST_EOR_INDX();
        begin
            RESET_IF_ERROR();
            $display("EOR (ind,X) [41]");

            `_TEST_ALU_INDX(8'h41, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_INDX(8'h41, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_INDX(8'h41, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_INDX(8'h41, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_INDX(8'h41, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)
        end
    endtask

    task TEST_ADC_INDX();
        begin
            RESET_IF_ERROR();
            $display("ADC (ind,X) [61] (decimal)");

            `SET_FLAG_D(1);
            `_TEST_ALU_INDX(8'h61, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_INDX(8'h61, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_INDX(8'h61, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_INDX(8'h61, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_INDX(8'h61, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_INDX(8'h61, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_INDX(8'h61, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_INDX(8'h61, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_INDX(8'h61, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            $display("ADC (ind,X) [61]");

            `SET_FLAG_D(0);
            `_TEST_ALU_INDX(8'h61, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_INDX(8'h61, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_INDX(8'h61, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_INDX(8'h61, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_INDX(8'h61, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_INDX(8'h61, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_INDX(8'h61, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_INDX(8'h61, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)
        end
    endtask

    task TEST_STA_INDX();
        begin
            RESET_IF_ERROR();
            $display("STA (ind,X) [81]");

            `_TEST_STORE_INDX(8'h81);
            `_TEST_STORE_INDX(8'h81);
            `_TEST_STORE_INDX(8'h81);
            `_TEST_STORE_INDX(8'h81);
            `_TEST_STORE_INDX(8'h81);
            `_TEST_STORE_INDX(8'h81);

            $display("* SAX (ind,X) [83]");

            `_TEST_STORE_INDX(8'h83);
            `_TEST_STORE_INDX(8'h83);
            `_TEST_STORE_INDX(8'h83);
            `_TEST_STORE_INDX(8'h83);
            `_TEST_STORE_INDX(8'h83);
            `_TEST_STORE_INDX(8'h83);
        end
    endtask

    task TEST_LDA_INDX();
        begin
            RESET_IF_ERROR();
            $display("LDA (ind,X) [A1]");

            `_TEST_LOAD_INDX(8'h3F, 8'h00, 0);  // nz
            `_TEST_LOAD_INDX(8'hF3, 8'h80, 0);  // Nz
            `_TEST_LOAD_INDX(8'h00, 8'h02, 0);  // nZ

            $display("* LAX (ind,X) [A3]");

            `_TEST_LOAD_INDX(8'h44, 8'h00, 1);  // nz
            `_TEST_LOAD_INDX(8'hCD, 8'h80, 1);  // Nz
            `_TEST_LOAD_INDX(8'h00, 8'h02, 1);  // nZ
        end
    endtask

    task TEST_CMP_INDX();
        begin
            RESET_IF_ERROR();
            $display("CMP (ind,X) [C1]");

            `_TEST_CMP_INDX(8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_INDX(8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_INDX(8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_INDX(8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_INDX(8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_INDX(8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_INDX(8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_INDX(8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)
        end
    endtask

    task TEST_SBC_INDX();
        begin
            RESET_IF_ERROR();
            $display("SBC (ind,X) [E1] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_INDX(8'hE1, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_INDX(8'hE1, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_INDX(8'hE1, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_INDX(8'hE1, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_INDX(8'hE1, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_INDX(8'hE1, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_INDX(8'hE1, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_INDX(8'hE1, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            $display("SBC (ind,X) [E1]");

            `SET_FLAG_D(0)
            `_TEST_ALU_INDX(8'hE1, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_INDX(8'hE1, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_INDX(8'hE1, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_INDX(8'hE1, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_INDX(8'hE1, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_INDX(8'hE1, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
        end
    endtask

    task TEST_PHA();
        begin
            RESET_IF_ERROR();
            $display("PHA [48]");

            `_TEST_PHA;
            `_TEST_PHA;
            `_TEST_PHA;
            `_TEST_PHA;
        end
    endtask

    task TEST_PHP();
        begin
            RESET_IF_ERROR();
            $display("PHP [08]");

            `_TEST_PHP(8'h02, 0, 0, 0, 0, 8'h30);
            `_TEST_PHP(8'h00, 0, 0, 0, 1, 8'h33);
            `_TEST_PHP(8'h80, 0, 0, 1, 0, 8'hB4);
            `_TEST_PHP(8'h00, 0, 0, 1, 1, 8'h37);
            `_TEST_PHP(8'h02, 0, 1, 0, 0, 8'h38);
            `_TEST_PHP(8'h00, 0, 1, 0, 1, 8'h3B);
            `_TEST_PHP(8'h80, 0, 1, 1, 0, 8'hBC);
            `_TEST_PHP(8'h00, 0, 1, 1, 1, 8'h3F);
            `_TEST_PHP(8'h02, 1, 0, 0, 0, 8'h70);
            `_TEST_PHP(8'h00, 1, 0, 0, 1, 8'h73);
            `_TEST_PHP(8'h80, 1, 0, 1, 0, 8'hF4);
            `_TEST_PHP(8'h00, 1, 0, 1, 1, 8'h77);
            `_TEST_PHP(8'h02, 1, 1, 0, 0, 8'h78);
            `_TEST_PHP(8'h00, 1, 1, 0, 1, 8'h7B);
            `_TEST_PHP(8'h80, 1, 1, 1, 0, 8'hFC);
            `_TEST_PHP(8'h00, 1, 1, 1, 1, 8'h7F);
        end
    endtask

    task TEST_PLA();
        begin
            RESET_IF_ERROR();
            $display("PLA [68]");

            `_TEST_PULL(1, 8'h00, 8'h7D, 8'h02);
            `_TEST_PULL(1, 8'h3E, 8'h7D, 8'h00);
            `_TEST_PULL(1, 8'h92, 8'h7D, 8'h80);
        end
    endtask

    task TEST_PLP();
        begin
            RESET_IF_ERROR();
            $display("PLP [28]");

            `_TEST_PULL(0, 8'h00, 8'h30, 8'h00);
            `_TEST_PULL(0, 8'hFF, 8'h30, 8'hCF);
            `_TEST_PULL(0, 8'h80, 8'h30, 8'h80);
            `_TEST_PULL(0, 8'h40, 8'h30, 8'h40);
            `_TEST_PULL(0, 8'h08, 8'h30, 8'h08);
            `_TEST_PULL(0, 8'h04, 8'h30, 8'h04);
            `_TEST_PULL(0, 8'h02, 8'h30, 8'h02);
            `_TEST_PULL(0, 8'h01, 8'h30, 8'h01);
        end
    endtask

    task TEST_JMP_ABS();
        begin
            RESET_IF_ERROR();
            $display("JMP abs [4C]");

            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
            `_TEST_JMP_ABS;
        end
    endtask

    task TEST_JMP_IND();
        begin
            RESET_IF_ERROR();
            $display("JMP ind [6C]");

            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
            `_TEST_JMP_IND;
        end
    endtask

    task TEST_BPL_BMI();
        begin
            RESET_IF_ERROR();
            $display("BPL [10]");

            `LOAD_IMM(8'hA9, 8'h80);
            `_TEST_BRANCH2(8'h10);

            `LOAD_IMM(8'hA9, 8'h40);
            `_TEST_BRANCH3(8'h10, 8'h40, 8'h20, 8'h62);
            `_TEST_BRANCH3(8'h10, 8'h40, 8'hE0, 8'h22);
            `_TEST_BRANCH3(8'h10, 8'hC0, 8'h20, 8'hE2);
            `_TEST_BRANCH3(8'h10, 8'hC0, 8'hE0, 8'hA2);
            `_TEST_BRANCH4(8'h10, 8'hE0, 8'h55, 8'h40, 8'h22, 8'h56);
            `_TEST_BRANCH4(8'h10, 8'h20, 8'hCD, 8'hC0, 8'hE2, 8'hCC);

            $display("BMI [30]");

            `LOAD_IMM(8'hA9, 8'h40);
            `_TEST_BRANCH2(8'h30);

            `LOAD_IMM(8'hA9, 8'h80);
            `_TEST_BRANCH3(8'h30, 8'h40, 8'h20, 8'h62);
            `_TEST_BRANCH3(8'h30, 8'h40, 8'hE0, 8'h22);
            `_TEST_BRANCH3(8'h30, 8'hC0, 8'h20, 8'hE2);
            `_TEST_BRANCH3(8'h30, 8'hC0, 8'hE0, 8'hA2);
            `_TEST_BRANCH4(8'h30, 8'hE0, 8'h55, 8'h40, 8'h22, 8'h56);
            `_TEST_BRANCH4(8'h30, 8'h20, 8'hCD, 8'hC0, 8'hE2, 8'hCC);
        end
    endtask

    task TEST_BVC_BVS();
        begin
            RESET_IF_ERROR();
            $display("BVC [50]");

            `SET_FLAG_V(1);
            `_TEST_BRANCH2(8'h50);

            `SET_FLAG_V(0);
            `_TEST_BRANCH3(8'h50, 8'h40, 8'h20, 8'h62);
            `_TEST_BRANCH3(8'h50, 8'h40, 8'hE0, 8'h22);
            `_TEST_BRANCH3(8'h50, 8'hC0, 8'h20, 8'hE2);
            `_TEST_BRANCH3(8'h50, 8'hC0, 8'hE0, 8'hA2);
            `_TEST_BRANCH4(8'h50, 8'hE0, 8'h55, 8'h40, 8'h22, 8'h56);
            `_TEST_BRANCH4(8'h50, 8'h20, 8'hCD, 8'hC0, 8'hE2, 8'hCC);

            $display("BVS [70]");

            `SET_FLAG_V(0);
            `_TEST_BRANCH2(8'h70);

            `SET_FLAG_V(1);
            `_TEST_BRANCH3(8'h70, 8'h40, 8'h20, 8'h62);
            `_TEST_BRANCH3(8'h70, 8'h40, 8'hE0, 8'h22);
            `_TEST_BRANCH3(8'h70, 8'hC0, 8'h20, 8'hE2);
            `_TEST_BRANCH3(8'h70, 8'hC0, 8'hE0, 8'hA2);
            `_TEST_BRANCH4(8'h70, 8'hE0, 8'h55, 8'h40, 8'h22, 8'h56);
            `_TEST_BRANCH4(8'h70, 8'h20, 8'hCD, 8'hC0, 8'hE2, 8'hCC);
        end
    endtask

    task TEST_BCC_BCS();
        begin
            RESET_IF_ERROR();
            $display("BCC [90]");

            `SET_FLAG_C(1);
            `_TEST_BRANCH2(8'h90);

            `SET_FLAG_C(0);
            `_TEST_BRANCH3(8'h90, 8'h40, 8'h20, 8'h62);
            `_TEST_BRANCH3(8'h90, 8'h40, 8'hE0, 8'h22);
            `_TEST_BRANCH3(8'h90, 8'hC0, 8'h20, 8'hE2);
            `_TEST_BRANCH3(8'h90, 8'hC0, 8'hE0, 8'hA2);
            `_TEST_BRANCH4(8'h90, 8'hE0, 8'h55, 8'h40, 8'h22, 8'h56);
            `_TEST_BRANCH4(8'h90, 8'h20, 8'hCD, 8'hC0, 8'hE2, 8'hCC);

            $display("BCS [B0]");

            `SET_FLAG_C(0);
            `_TEST_BRANCH2(8'hB0);

            `SET_FLAG_C(1);
            `_TEST_BRANCH3(8'hB0, 8'h40, 8'h20, 8'h62);
            `_TEST_BRANCH3(8'hB0, 8'h40, 8'hE0, 8'h22);
            `_TEST_BRANCH3(8'hB0, 8'hC0, 8'h20, 8'hE2);
            `_TEST_BRANCH3(8'hB0, 8'hC0, 8'hE0, 8'hA2);
            `_TEST_BRANCH4(8'hB0, 8'hE0, 8'h55, 8'h40, 8'h22, 8'h56);
            `_TEST_BRANCH4(8'hB0, 8'h20, 8'hCD, 8'hC0, 8'hE2, 8'hCC);
        end
    endtask

    task TEST_BNE_BEQ();
        begin
            RESET_IF_ERROR();
            $display("BNE [D0]");

            `LOAD_IMM(8'hA9, 8'h00);
            `_TEST_BRANCH2(8'hD0);

            `LOAD_IMM(8'hA9, 8'h40);
            `_TEST_BRANCH3(8'hD0, 8'h40, 8'h20, 8'h62);
            `_TEST_BRANCH3(8'hD0, 8'h40, 8'hE0, 8'h22);
            `_TEST_BRANCH3(8'hD0, 8'hC0, 8'h20, 8'hE2);
            `_TEST_BRANCH3(8'hD0, 8'hC0, 8'hE0, 8'hA2);
            `_TEST_BRANCH4(8'hD0, 8'hE0, 8'h55, 8'h40, 8'h22, 8'h56);
            `_TEST_BRANCH4(8'hD0, 8'h20, 8'hCD, 8'hC0, 8'hE2, 8'hCC);

            $display("BEQ [F0]");

            `LOAD_IMM(8'hA9, 8'h40);
            `_TEST_BRANCH2(8'hF0);

            `LOAD_IMM(8'hA9, 8'h00);
            `_TEST_BRANCH3(8'hF0, 8'h40, 8'h20, 8'h62);
            `_TEST_BRANCH3(8'hF0, 8'h40, 8'hE0, 8'h22);
            `_TEST_BRANCH3(8'hF0, 8'hC0, 8'h20, 8'hE2);
            `_TEST_BRANCH3(8'hF0, 8'hC0, 8'hE0, 8'hA2);
            `_TEST_BRANCH4(8'hF0, 8'hE0, 8'h55, 8'h40, 8'h22, 8'h56);
            `_TEST_BRANCH4(8'hF0, 8'h20, 8'hCD, 8'hC0, 8'hE2, 8'hCC);
        end
    endtask

    task TEST_ORA_INDY();
        begin
            RESET_IF_ERROR();
            $display("ORA (ind),Y [11]");

            `_TEST_ALU_INDY5(8'h11, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_INDY5(8'h11, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_INDY5(8'h11, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_INDY5(8'h11, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_INDY5(8'h11, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_INDY5(8'h11, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)

            `_TEST_ALU_INDY6(8'h11, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_INDY6(8'h11, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_INDY6(8'h11, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_INDY6(8'h11, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_INDY6(8'h11, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_INDY6(8'h11, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)
        end
    endtask

    task TEST_AND_INDY();
        begin
            RESET_IF_ERROR();
            $display("AND (ind),Y [31]");

            `_TEST_ALU_INDY5(8'h31, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_INDY5(8'h31, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_INDY5(8'h31, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_INDY5(8'h31, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_INDY5(8'h31, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)

            `_TEST_ALU_INDY6(8'h31, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_INDY6(8'h31, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_INDY6(8'h31, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_INDY6(8'h31, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_INDY6(8'h31, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)
        end
    endtask

    task TEST_EOR_INDY();
        begin
            RESET_IF_ERROR();
            $display("EOR (ind),Y [51]");

            `_TEST_ALU_INDY5(8'h51, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_INDY5(8'h51, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_INDY5(8'h51, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_INDY5(8'h51, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_INDY5(8'h51, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)

            `_TEST_ALU_INDY6(8'h51, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_INDY6(8'h51, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_INDY6(8'h51, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_INDY6(8'h51, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_INDY6(8'h51, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)
        end
    endtask

    task TEST_ADC_INDY();
        begin
            RESET_IF_ERROR();
            $display("ADC (ind),Y [71] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_INDY5(8'h71, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_INDY5(8'h71, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_INDY5(8'h71, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_INDY5(8'h71, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_INDY5(8'h71, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_INDY5(8'h71, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_INDY5(8'h71, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_INDY5(8'h71, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_INDY5(8'h71, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            `_TEST_ALU_INDY6(8'h71, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_INDY6(8'h71, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_INDY6(8'h71, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_INDY6(8'h71, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_INDY6(8'h71, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_INDY6(8'h71, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_INDY6(8'h71, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_INDY6(8'h71, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_INDY6(8'h71, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            $display("ADC (ind),Y [71]");

            `SET_FLAG_D(0)
            `_TEST_ALU_INDY5(8'h71, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_INDY5(8'h71, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_INDY5(8'h71, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_INDY5(8'h71, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_INDY5(8'h71, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_INDY5(8'h71, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_INDY5(8'h71, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_INDY5(8'h71, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)

            `_TEST_ALU_INDY6(8'h71, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_INDY6(8'h71, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_INDY6(8'h71, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_INDY6(8'h71, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_INDY6(8'h71, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_INDY6(8'h71, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_INDY6(8'h71, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_INDY6(8'h71, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)
        end
    endtask

    task TEST_STA_INDY();
        begin
            RESET_IF_ERROR();
            $display("STA (ind),Y [91]");

            `_TEST_STORE_INDY5;
            `_TEST_STORE_INDY5;
            `_TEST_STORE_INDY5;
            `_TEST_STORE_INDY5;
            `_TEST_STORE_INDY5;

            `_TEST_STORE_INDY6;
            `_TEST_STORE_INDY6;
            `_TEST_STORE_INDY6;
            `_TEST_STORE_INDY6;
            `_TEST_STORE_INDY6;
        end
    endtask

    task TEST_LDA_INDY();
        begin
            RESET_IF_ERROR();
            $display("LDA (ind),Y [B1]");

            `_TEST_LOAD_INDY5(8'h3F, 8'h00, 0);  // nz
            `_TEST_LOAD_INDY5(8'hF3, 8'h80, 0);  // Nz
            `_TEST_LOAD_INDY5(8'h00, 8'h02, 0);  // nZ

            `_TEST_LOAD_INDY6(8'h3F, 8'h00, 0);  // nz
            `_TEST_LOAD_INDY6(8'hF3, 8'h80, 0);  // Nz
            `_TEST_LOAD_INDY6(8'h00, 8'h02, 0);  // nZ

            $display("* LAX (ind),Y [B3]");

            `_TEST_LOAD_INDY5(8'h44, 8'h00, 1);  // nz
            `_TEST_LOAD_INDY5(8'hCD, 8'h80, 1);  // Nz
            `_TEST_LOAD_INDY5(8'h00, 8'h02, 1);  // nZ

            `_TEST_LOAD_INDY6(8'h44, 8'h00, 1);  // nz
            `_TEST_LOAD_INDY6(8'hCD, 8'h80, 1);  // Nz
            `_TEST_LOAD_INDY6(8'h00, 8'h02, 1);  // nZ
        end
    endtask

    task TEST_CMP_INDY();
        begin
            RESET_IF_ERROR();
            $display("CMP (ind),Y [D1]");

            `_TEST_CMP_INDY5(8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_INDY5(8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_INDY5(8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_INDY5(8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_INDY5(8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_INDY5(8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_INDY5(8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_INDY5(8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)

            `_TEST_CMP_INDY6(8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_INDY6(8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_INDY6(8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_INDY6(8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_INDY6(8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_INDY6(8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_INDY6(8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_INDY6(8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)
        end
    endtask

    task TEST_SBC_INDY();
        begin
            RESET_IF_ERROR();
            $display("SBC (ind),Y [F1] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_INDY5(8'hF1, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_INDY5(8'hF1, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_INDY5(8'hF1, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_INDY5(8'hF1, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_INDY5(8'hF1, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_INDY5(8'hF1, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_INDY5(8'hF1, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_INDY5(8'hF1, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            `_TEST_ALU_INDY6(8'hF1, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_INDY6(8'hF1, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_INDY6(8'hF1, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_INDY6(8'hF1, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_INDY6(8'hF1, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_INDY6(8'hF1, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_INDY6(8'hF1, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_INDY6(8'hF1, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            $display("SBC (ind),Y [F1]");

            `SET_FLAG_D(0)
            `_TEST_ALU_INDY5(8'hF1, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_INDY5(8'hF1, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_INDY5(8'hF1, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_INDY5(8'hF1, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_INDY5(8'hF1, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_INDY5(8'hF1, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)

            `_TEST_ALU_INDY6(8'hF1, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_INDY6(8'hF1, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_INDY6(8'hF1, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_INDY6(8'hF1, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_INDY6(8'hF1, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_INDY6(8'hF1, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
        end
    endtask

    task TEST_ORA_ABSY();
        begin
            RESET_IF_ERROR();
            $display("ORA abs,Y [19]");

            `_TEST_ALU_ABSY4(8'h19, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_ABSY4(8'h19, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_ABSY4(8'h19, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_ABSY4(8'h19, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_ABSY4(8'h19, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_ABSY4(8'h19, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)

            `_TEST_ALU_ABSY5(8'h19, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_ABSY5(8'h19, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_ABSY5(8'h19, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_ABSY5(8'h19, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_ABSY5(8'h19, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_ABSY5(8'h19, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)
        end
    endtask

    task TEST_AND_ABSY();
        begin
            RESET_IF_ERROR();
            $display("AND abs,Y [39]");

            `_TEST_ALU_ABSY4(8'h39, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_ABSY4(8'h39, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_ABSY4(8'h39, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_ABSY4(8'h39, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_ABSY4(8'h39, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)

            `_TEST_ALU_ABSY5(8'h39, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_ABSY5(8'h39, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_ABSY5(8'h39, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_ABSY5(8'h39, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_ABSY5(8'h39, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)
        end
    endtask

    task TEST_EOR_ABSY();
        begin
            RESET_IF_ERROR();
            $display("EOR abs,Y [59]");

            `_TEST_ALU_ABSY4(8'h59, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_ABSY4(8'h59, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_ABSY4(8'h59, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_ABSY4(8'h59, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_ABSY4(8'h59, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)

            `_TEST_ALU_ABSY5(8'h59, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_ABSY5(8'h59, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_ABSY5(8'h59, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_ABSY5(8'h59, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_ABSY5(8'h59, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)
        end
    endtask

    task TEST_ADC_ABSY();
        begin
            RESET_IF_ERROR();
            $display("ADC abs,Y [79] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_ABSY4(8'h79, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_ABSY4(8'h79, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_ABSY4(8'h79, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_ABSY4(8'h79, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_ABSY4(8'h79, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_ABSY4(8'h79, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_ABSY4(8'h79, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_ABSY4(8'h79, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_ABSY4(8'h79, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            `_TEST_ALU_ABSY5(8'h79, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_ABSY5(8'h79, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_ABSY5(8'h79, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_ABSY5(8'h79, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_ABSY5(8'h79, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_ABSY5(8'h79, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_ABSY5(8'h79, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_ABSY5(8'h79, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_ABSY5(8'h79, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            $display("ADC abs,Y [79]");

            `SET_FLAG_D(0)
            `_TEST_ALU_ABSY4(8'h79, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_ABSY4(8'h79, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_ABSY4(8'h79, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_ABSY4(8'h79, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_ABSY4(8'h79, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_ABSY4(8'h79, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_ABSY4(8'h79, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_ABSY4(8'h79, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)

            `_TEST_ALU_ABSY5(8'h79, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_ABSY5(8'h79, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_ABSY5(8'h79, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_ABSY5(8'h79, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_ABSY5(8'h79, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_ABSY5(8'h79, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_ABSY5(8'h79, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_ABSY5(8'h79, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)
        end
    endtask

    task TEST_STA_ABSY();
        begin
            RESET_IF_ERROR();
            $display("STA abs,Y [99]");

            `_TEST_STORE_ABSY4;
            `_TEST_STORE_ABSY4;
            `_TEST_STORE_ABSY4;
            `_TEST_STORE_ABSY4;
            `_TEST_STORE_ABSY4;

            `_TEST_STORE_ABSY5;
            `_TEST_STORE_ABSY5;
            `_TEST_STORE_ABSY5;
            `_TEST_STORE_ABSY5;
            `_TEST_STORE_ABSY5;
        end
    endtask

    task TEST_LDA_ABSY();
        begin
            RESET_IF_ERROR();
            $display("LDA abs,Y [B9]");

            `_TEST_LOAD_ABSY4(8'h3F, 8'h00, 0);  // nz
            `_TEST_LOAD_ABSY4(8'hF3, 8'h80, 0);  // Nz
            `_TEST_LOAD_ABSY4(8'h00, 8'h02, 0);  // nZ

            `_TEST_LOAD_ABSY5(8'h3F, 8'h00, 0);  // nz
            `_TEST_LOAD_ABSY5(8'hF3, 8'h80, 0);  // Nz
            `_TEST_LOAD_ABSY5(8'h00, 8'h02, 0);  // nZ

            $display("* LAX abs,Y [BF]");

            `_TEST_LOAD_ABSY4(8'h44, 8'h00, 1);  // nz
            `_TEST_LOAD_ABSY4(8'hCD, 8'h80, 1);  // Nz
            `_TEST_LOAD_ABSY4(8'h00, 8'h02, 1);  // nZ

            `_TEST_LOAD_ABSY5(8'h44, 8'h00, 1);  // nz
            `_TEST_LOAD_ABSY5(8'hCD, 8'h80, 1);  // Nz
            `_TEST_LOAD_ABSY5(8'h00, 8'h02, 1);  // nZ
        end
    endtask

    task TEST_CMP_ABSY();
        begin
            RESET_IF_ERROR();
            $display("CMP abs,Y [D9]");

            `_TEST_CMP_ABSY4(8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ABSY4(8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ABSY4(8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ABSY4(8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ABSY4(8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ABSY4(8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ABSY4(8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ABSY4(8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)

            `_TEST_CMP_ABSY5(8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ABSY5(8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ABSY5(8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ABSY5(8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ABSY5(8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ABSY5(8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ABSY5(8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ABSY5(8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)
        end
    endtask

    task TEST_SBC_ABSY();
        begin
            RESET_IF_ERROR();
            $display("SBC abs,Y [F9] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_ABSY4(8'hF9, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_ABSY4(8'hF9, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_ABSY4(8'hF9, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_ABSY4(8'hF9, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_ABSY4(8'hF9, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_ABSY4(8'hF9, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_ABSY4(8'hF9, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_ABSY4(8'hF9, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            `_TEST_ALU_ABSY5(8'hF9, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_ABSY5(8'hF9, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_ABSY5(8'hF9, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_ABSY5(8'hF9, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_ABSY5(8'hF9, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_ABSY5(8'hF9, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_ABSY5(8'hF9, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_ABSY5(8'hF9, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            $display("SBC abs,Y [F9]");

            `SET_FLAG_D(0)
            `_TEST_ALU_ABSY4(8'hF9, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_ABSY4(8'hF9, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_ABSY4(8'hF9, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_ABSY4(8'hF9, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_ABSY4(8'hF9, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_ABSY4(8'hF9, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)

            `_TEST_ALU_ABSY5(8'hF9, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_ABSY5(8'hF9, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_ABSY5(8'hF9, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_ABSY5(8'hF9, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_ABSY5(8'hF9, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_ABSY5(8'hF9, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
        end
    endtask

    task TEST_ORA_ABSX();
        begin
            RESET_IF_ERROR();
            $display("ORA abs,X [1D]");

            `_TEST_ALU_ABSX4(8'h1D, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_ABSX4(8'h1D, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_ABSX4(8'h1D, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_ABSX4(8'h1D, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_ABSX4(8'h1D, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_ABSX4(8'h1D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)

            `_TEST_ALU_ABSX5(8'h1D, 8'h00, 8'hAA, 0, 8'hAA, 8'h7D, 8'h80);  // 00 | AA = AA (Nz)
            `_TEST_ALU_ABSX5(8'h1D, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 | AA = FF (Nz)
            `_TEST_ALU_ABSX5(8'h1D, 8'hC3, 8'h55, 0, 8'hD7, 8'h7D, 8'h80);  // C3 | 55 = D7 (Nz)
            `_TEST_ALU_ABSX5(8'h1D, 8'h55, 8'h00, 0, 8'h55, 8'h7D, 8'h00);  // 55 | 00 = 55 (nz)
            `_TEST_ALU_ABSX5(8'h1D, 8'h05, 8'hA0, 0, 8'hA5, 8'h7D, 8'h80);  // 05 | A0 = A5 (Nz)
            `_TEST_ALU_ABSX5(8'h1D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 | 00 = 00 (nZ)
        end
    endtask

    task TEST_AND_ABSX();
        begin
            RESET_IF_ERROR();
            $display("AND abs,X [3D]");

            `_TEST_ALU_ABSX4(8'h3D, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_ABSX4(8'h3D, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_ABSX4(8'h3D, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_ABSX4(8'h3D, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_ABSX4(8'h3D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)

            `_TEST_ALU_ABSX5(8'h3D, 8'hFF, 8'h55, 0, 8'h55, 8'h7D, 8'h00);  // FF & 55 = 55 (nz)
            `_TEST_ALU_ABSX5(8'h3D, 8'h55, 8'hAA, 0, 8'h00, 8'h7D, 8'h02);  // 55 & AA = 00 (nZ)
            `_TEST_ALU_ABSX5(8'h3D, 8'hFF, 8'hF0, 0, 8'hF0, 8'h7D, 8'h80);  // FF & F0 = F0 (Nz)
            `_TEST_ALU_ABSX5(8'h3D, 8'h0F, 8'hFF, 0, 8'h0F, 8'h7D, 8'h00);  // 0F & FF = 0F (nz)
            `_TEST_ALU_ABSX5(8'h3D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 & 00 = 00 (nZ)
        end
    endtask

    task TEST_EOR_ABSX();
        begin
            RESET_IF_ERROR();
            $display("EOR abs,X [5D]");

            `_TEST_ALU_ABSX4(8'h5D, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_ABSX4(8'h5D, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_ABSX4(8'h5D, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_ABSX4(8'h5D, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_ABSX4(8'h5D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)

            `_TEST_ALU_ABSX5(8'h5D, 8'hFF, 8'h55, 0, 8'hAA, 8'h7D, 8'h80);  // FF ^ 55 = AA (Nz)
            `_TEST_ALU_ABSX5(8'h5D, 8'h55, 8'hAA, 0, 8'hFF, 8'h7D, 8'h80);  // 55 ^ AA = FF (Nz)
            `_TEST_ALU_ABSX5(8'h5D, 8'hFF, 8'hF0, 0, 8'h0F, 8'h7D, 8'h00);  // FF ^ F0 = 0F (nz)
            `_TEST_ALU_ABSX5(8'h5D, 8'h0F, 8'hFF, 0, 8'hF0, 8'h7D, 8'h80);  // 0F ^ FF = F0 (Nz)
            `_TEST_ALU_ABSX5(8'h5D, 8'h00, 8'h00, 0, 8'h00, 8'h7D, 8'h02);  // 00 ^ 00 = 00 (nZ)
        end
    endtask

    task TEST_ADC_ABSX();
        begin
            RESET_IF_ERROR();
            $display("ADC abs,X [7D] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_ABSX4(8'h7D, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_ABSX4(8'h7D, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_ABSX4(8'h7D, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_ABSX4(8'h7D, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_ABSX4(8'h7D, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_ABSX4(8'h7D, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_ABSX4(8'h7D, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_ABSX4(8'h7D, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_ABSX4(8'h7D, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            `_TEST_ALU_ABSX5(8'h7D, 8'h22, 8'h33, 0, 8'h55, 8'h3C, 8'h00);  // 0 + 22 + 33 = 55 (nvzc)
            `_TEST_ALU_ABSX5(8'h7D, 8'h34, 8'h41, 1, 8'h76, 8'h3C, 8'h00);  // 1 + 34 + 41 = 76 (nvzc)
            `_TEST_ALU_ABSX5(8'h7D, 8'h08, 8'h04, 0, 8'h12, 8'h3C, 8'h00);  // 0 + 08 + 04 = 12 (nvzc)
            `_TEST_ALU_ABSX5(8'h7D, 8'h64, 8'h22, 0, 8'h86, 8'h3C, 8'hC0);  // 0 + 64 + 22 = 86 (NVzc)
            `_TEST_ALU_ABSX5(8'h7D, 8'h64, 8'h60, 0, 8'h24, 8'h3C, 8'hC1);  // 0 + 64 + 60 = 24 (NVzC)
            `_TEST_ALU_ABSX5(8'h7D, 8'hF2, 8'hC5, 0, 8'h17, 8'h3C, 8'h81);  // 0 + F2 + C5 = 17 (NvzC)
            `_TEST_ALU_ABSX5(8'h7D, 8'h80, 8'h80, 0, 8'h60, 8'h3C, 8'h43);  // 0 + 80 + 80 = 60 (nVZC)
            `_TEST_ALU_ABSX5(8'h7D, 8'h80, 8'h7F, 1, 8'h66, 8'h3C, 8'h03);  // 1 + 80 + 7F = 66 (nvZC)
            `_TEST_ALU_ABSX5(8'h7D, 8'hFF, 8'h88, 0, 8'hED, 8'h3C, 8'h81);  // 0 + FF + 88 = ED (NvzC)

            $display("ADC abs,X [7D]");

            `SET_FLAG_D(0)
            `_TEST_ALU_ABSX4(8'h7D, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_ABSX4(8'h7D, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_ABSX4(8'h7D, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_ABSX4(8'h7D, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_ABSX4(8'h7D, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_ABSX4(8'h7D, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_ABSX4(8'h7D, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_ABSX4(8'h7D, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)

            `_TEST_ALU_ABSX5(8'h7D, 8'h2D, 8'h45, 0, 8'h72, 8'h3C, 8'h00);  // 0 + 2D + 45 = 72 (nvzc)
            `_TEST_ALU_ABSX5(8'h7D, 8'h5A, 8'h64, 1, 8'hBF, 8'h3C, 8'hC0);  // 1 + 5A + 64 = BF (NVzc)
            `_TEST_ALU_ABSX5(8'h7D, 8'hCD, 8'h24, 0, 8'hF1, 8'h3C, 8'h80);  // 0 + CD + 24 = F1 (Nvzc)
            `_TEST_ALU_ABSX5(8'h7D, 8'hB4, 8'h57, 1, 8'h0C, 8'h3C, 8'h01);  // 1 + B4 + 57 = 0C (nvzC)
            `_TEST_ALU_ABSX5(8'h7D, 8'h00, 8'h00, 0, 8'h00, 8'h3C, 8'h02);  // 0 + 00 + 00 = 00 (nvZc)
            `_TEST_ALU_ABSX5(8'h7D, 8'hBA, 8'hA0, 0, 8'h5A, 8'h3C, 8'h41);  // 0 + BA + A0 = 5A (nVzC)
            `_TEST_ALU_ABSX5(8'h7D, 8'hFF, 8'h00, 1, 8'h00, 8'h3C, 8'h03);  // 1 + FF + 00 = 00 (nvZC)
            `_TEST_ALU_ABSX5(8'h7D, 8'hFF, 8'hFF, 0, 8'hFE, 8'h3C, 8'h81);  // 0 + FF + FF = FE (NvzC)
        end
    endtask

    task TEST_STA_ABSX();
        begin
            RESET_IF_ERROR();
            $display("STA abs,X [9D]");

            `_TEST_STORE_ABSX4;
            `_TEST_STORE_ABSX4;
            `_TEST_STORE_ABSX4;
            `_TEST_STORE_ABSX4;
            `_TEST_STORE_ABSX4;

            `_TEST_STORE_ABSX5;
            `_TEST_STORE_ABSX5;
            `_TEST_STORE_ABSX5;
            `_TEST_STORE_ABSX5;
            `_TEST_STORE_ABSX5;
        end
    endtask

    task TEST_LDx_ABSX();
        begin
            RESET_IF_ERROR();
            $display("LDA abs,X [BD]");

            `_TEST_LOAD_ABSX4(8'hBD, 8'hA2, 8'h3F, 0, 8'h00);  // nz
            `_TEST_LOAD_ABSX4(8'hBD, 8'hA2, 8'hF3, 0, 8'h80);  // Nz
            `_TEST_LOAD_ABSX4(8'hBD, 8'hA2, 8'h00, 0, 8'h02);  // nZ

            `_TEST_LOAD_ABSX5(8'hBD, 8'hA2, 8'h3F, 0, 8'h00);  // nz
            `_TEST_LOAD_ABSX5(8'hBD, 8'hA2, 8'hF3, 0, 8'h80);  // Nz
            `_TEST_LOAD_ABSX5(8'hBD, 8'hA2, 8'h00, 0, 8'h02);  // nZ

            $display("LDX abs,Y [BE]");

            `_TEST_LOAD_ABSX4(8'hBE, 8'hA0, 8'h33, 1, 8'h00);  // nz
            `_TEST_LOAD_ABSX4(8'hBE, 8'hA0, 8'hBF, 1, 8'h80);  // Nz
            `_TEST_LOAD_ABSX4(8'hBE, 8'hA0, 8'h00, 1, 8'h02);  // nZ

            `_TEST_LOAD_ABSX5(8'hBE, 8'hA0, 8'h33, 1, 8'h00);  // nz
            `_TEST_LOAD_ABSX5(8'hBE, 8'hA0, 8'hBF, 1, 8'h80);  // Nz
            `_TEST_LOAD_ABSX5(8'hBE, 8'hA0, 8'h00, 1, 8'h02);  // nZ

            $display("LDY abs,X [BC]");

            `_TEST_LOAD_ABSX4(8'hBC, 8'hA2, 8'h1F, 2, 8'h00);  // nz
            `_TEST_LOAD_ABSX4(8'hBC, 8'hA2, 8'hEA, 2, 8'h80);  // Nz
            `_TEST_LOAD_ABSX4(8'hBC, 8'hA2, 8'h00, 2, 8'h02);  // nZ

            `_TEST_LOAD_ABSX5(8'hBC, 8'hA2, 8'h1F, 2, 8'h00);  // nz
            `_TEST_LOAD_ABSX5(8'hBC, 8'hA2, 8'hEA, 2, 8'h80);  // Nz
            `_TEST_LOAD_ABSX5(8'hBC, 8'hA2, 8'h00, 2, 8'h02);  // nZ
        end
    endtask

    task TEST_CMP_ABSX();
        begin
            RESET_IF_ERROR();
            $display("CMP abs,X [DD]");

            `_TEST_CMP_ABSX4(8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ABSX4(8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ABSX4(8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ABSX4(8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ABSX4(8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ABSX4(8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ABSX4(8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ABSX4(8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)

            `_TEST_CMP_ABSX5(8'h42, 8'h62, 8'h80);    // 42 < 62 (Nzc)
            `_TEST_CMP_ABSX5(8'h42, 8'hC4, 8'h00);    // 42 < C4 (nzc)
            `_TEST_CMP_ABSX5(8'h16, 8'h16, 8'h03);    // 16 = 16 (nZC)
            `_TEST_CMP_ABSX5(8'h4B, 8'h29, 8'h01);    // 48 > 29 (nzC)
            `_TEST_CMP_ABSX5(8'hC4, 8'hF7, 8'h80);    // C4 < F7 (Nzc)
            `_TEST_CMP_ABSX5(8'hB7, 8'h9B, 8'h01);    // B7 > 9B (nzC)
            `_TEST_CMP_ABSX5(8'hED, 8'h6D, 8'h81);    // ED > 6D (NzC)
            `_TEST_CMP_ABSX5(8'hAF, 8'hAF, 8'h03);    // AF = AF (nZC)
        end
    endtask

    task TEST_SBC_ABSX();
        begin
            RESET_IF_ERROR();
            $display("SBC abs,X [FD] (decimal)");

            `SET_FLAG_D(1)
            `_TEST_ALU_ABSX4(8'hFD, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_ABSX4(8'hFD, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_ABSX4(8'hFD, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_ABSX4(8'hFD, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_ABSX4(8'hFD, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_ABSX4(8'hFD, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_ABSX4(8'hFD, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_ABSX4(8'hFD, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            `_TEST_ALU_ABSX5(8'hFD, 8'h97, 8'h12, 1, 8'h85, 8'h3C, 8'h81);  // C 97 - 12 = 85 (NvzC)
            `_TEST_ALU_ABSX5(8'hFD, 8'h98, 8'h82, 1, 8'h16, 8'h3C, 8'h01);  // C 98 - 82 = 16 (nvzC)
            `_TEST_ALU_ABSX5(8'hFD, 8'h83, 8'h95, 1, 8'h88, 8'h3C, 8'h80);  // C 83 - 95 = 88 (Nvzc)
            `_TEST_ALU_ABSX5(8'hFD, 8'h62, 8'h14, 1, 8'h48, 8'h3C, 8'h01);  // C 62 - 14 = 48 (nvzC)
            `_TEST_ALU_ABSX5(8'hFD, 8'h65, 8'h73, 1, 8'h92, 8'h3C, 8'h80);  // C 65 - 73 = 92 (Nvzc)
            `_TEST_ALU_ABSX5(8'hFD, 8'h51, 8'h94, 1, 8'h57, 8'h3C, 8'hC0);  // C 51 - 94 = 57 (NVzc)
            `_TEST_ALU_ABSX5(8'hFD, 8'h22, 8'h22, 1, 8'h00, 8'h3C, 8'h03);  // C 22 - 22 = 00 (nvZC)
            `_TEST_ALU_ABSX5(8'hFD, 8'h95, 8'h95, 1, 8'h00, 8'h3C, 8'h03);  // C 95 - 95 = 00 (nvZC)

            $display("SBC abs,X [FD]");

            `SET_FLAG_D(0)
            `_TEST_ALU_ABSX4(8'hFD, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_ABSX4(8'hFD, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_ABSX4(8'hFD, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_ABSX4(8'hFD, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_ABSX4(8'hFD, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_ABSX4(8'hFD, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)

            `_TEST_ALU_ABSX5(8'hFD, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
            `_TEST_ALU_ABSX5(8'hFD, 8'hB6, 8'hF0, 1, 8'hC6, 8'h3C, 8'h80);  // C B6 - F0 = C6 (Nvzc)
            `_TEST_ALU_ABSX5(8'hFD, 8'hC6, 8'h64, 0, 8'h61, 8'h3C, 8'h41);  // c C6 - 64 = 61 (nVzC)
            `_TEST_ALU_ABSX5(8'hFD, 8'h00, 8'h33, 1, 8'hCD, 8'h3C, 8'h80);  // C 00 - 33 = CD (Nvzc)
            `_TEST_ALU_ABSX5(8'hFD, 8'h16, 8'h16, 1, 8'h00, 8'h3C, 8'h03);  // C 16 - 16 = 00 (nvZC)
            `_TEST_ALU_ABSX5(8'hFD, 8'hD7, 8'h21, 1, 8'hB6, 8'h3C, 8'h81);  // C D7 - 21 = B6 (NvzC)
        end
    endtask

    task TEST_ASL_ABSX();
        begin
            RESET_IF_ERROR();
            $display("ASL abs,X [1E]");

            `_TEST_ALU_RMW_ABSX6(8'h1E, 8'h50, 0, 8'hA0, 8'h7C, 8'h80);     // 50 << 1 = A0 (Nzc)
            `_TEST_ALU_RMW_ABSX6(8'h1E, 8'hA0, 0, 8'h40, 8'h7C, 8'h01);     // A0 << 1 = 40 (nzC)
            `_TEST_ALU_RMW_ABSX6(8'h1E, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABSX6(8'h1E, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABSX6(8'h1E, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 << 1 = 00 (nZc)

            `_TEST_ALU_RMW_ABSX7(8'h1E, 8'h50, 0, 8'hA0, 8'h7C, 8'h80);     // 50 << 1 = A0 (Nzc)
            `_TEST_ALU_RMW_ABSX7(8'h1E, 8'hA0, 0, 8'h40, 8'h7C, 8'h01);     // A0 << 1 = 40 (nzC)
            `_TEST_ALU_RMW_ABSX7(8'h1E, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABSX7(8'h1E, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABSX7(8'h1E, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 << 1 = 00 (nZc)
        end
    endtask

    task TEST_ROL_ABSX();
        begin
            RESET_IF_ERROR();
            $display("ROL abs,X [3E]");

            `_TEST_ALU_RMW_ABSX6(8'h3E, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // c 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABSX6(8'h3E, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // c 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABSX6(8'h3E, 8'h00, 1, 8'h01, 8'h7C, 8'h00);     // C 00 << 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABSX6(8'h3E, 8'h01, 0, 8'h02, 8'h7C, 8'h00);     // c 01 << 1 = 02 (nzc)

            `_TEST_ALU_RMW_ABSX7(8'h3E, 8'h40, 0, 8'h80, 8'h7C, 8'h80);     // c 40 << 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABSX7(8'h3E, 8'h80, 0, 8'h00, 8'h7C, 8'h03);     // c 80 << 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABSX7(8'h3E, 8'h00, 1, 8'h01, 8'h7C, 8'h00);     // C 00 << 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABSX7(8'h3E, 8'h01, 0, 8'h02, 8'h7C, 8'h00);     // c 01 << 1 = 02 (nzc)
        end
    endtask

    task TEST_LSR_ABSX();
        begin
            RESET_IF_ERROR();
            $display("LSR abs,X [5E]");

            `_TEST_ALU_RMW_ABSX6(8'h5E, 8'h0A, 0, 8'h05, 8'h7C, 8'h00);     // 0A >> 1 = 05 (nzc)
            `_TEST_ALU_RMW_ABSX6(8'h5E, 8'h05, 0, 8'h02, 8'h7C, 8'h01);     // 05 >> 1 = 02 (nzC)
            `_TEST_ALU_RMW_ABSX6(8'h5E, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABSX6(8'h5E, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABSX6(8'h5E, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 >> 1 = 00 (nZc)

            `_TEST_ALU_RMW_ABSX7(8'h5E, 8'h0A, 0, 8'h05, 8'h7C, 8'h00);     // 0A >> 1 = 05 (nzc)
            `_TEST_ALU_RMW_ABSX7(8'h5E, 8'h05, 0, 8'h02, 8'h7C, 8'h01);     // 05 >> 1 = 02 (nzC)
            `_TEST_ALU_RMW_ABSX7(8'h5E, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABSX7(8'h5E, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABSX7(8'h5E, 8'h00, 0, 8'h00, 8'h7C, 8'h02);     // 00 >> 1 = 00 (nZc)
        end
    endtask

    task TEST_ROR_ABSX();
        begin
            RESET_IF_ERROR();
            $display("ROR abs,X [7E]");

            `_TEST_ALU_RMW_ABSX6(8'h7E, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // c 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABSX6(8'h7E, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // c 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABSX6(8'h7E, 8'h00, 1, 8'h80, 8'h7C, 8'h80);     // C 00 >> 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABSX6(8'h7E, 8'h80, 0, 8'h40, 8'h7C, 8'h00);     // c 80 >> 1 = 40 (nzc)

            `_TEST_ALU_RMW_ABSX7(8'h7E, 8'h02, 0, 8'h01, 8'h7C, 8'h00);     // c 02 >> 1 = 01 (nzc)
            `_TEST_ALU_RMW_ABSX7(8'h7E, 8'h01, 0, 8'h00, 8'h7C, 8'h03);     // c 01 >> 1 = 00 (nZC)
            `_TEST_ALU_RMW_ABSX7(8'h7E, 8'h00, 1, 8'h80, 8'h7C, 8'h80);     // C 00 >> 1 = 80 (Nzc)
            `_TEST_ALU_RMW_ABSX7(8'h7E, 8'h80, 0, 8'h40, 8'h7C, 8'h00);     // c 80 >> 1 = 40 (nzc)
        end
    endtask

    task TEST_DEC_ABSX();
        begin
            RESET_IF_ERROR();
            $display("DEC abs,X [DE]");

            `_TEST_ALU_RMW_ABSX6(8'hDE, 8'h02, 0, 8'h01, 8'h7D, 8'h00);     // 02 - 1 = 01 (nz)
            `_TEST_ALU_RMW_ABSX6(8'hDE, 8'h01, 0, 8'h00, 8'h7D, 8'h02);     // 01 - 1 = 00 (nZ)
            `_TEST_ALU_RMW_ABSX6(8'hDE, 8'h00, 0, 8'hFF, 8'h7D, 8'h80);     // 00 - 1 = FF (Nz)

            `_TEST_ALU_RMW_ABSX7(8'hDE, 8'h02, 0, 8'h01, 8'h7D, 8'h00);     // 02 - 1 = 01 (nz)
            `_TEST_ALU_RMW_ABSX7(8'hDE, 8'h01, 0, 8'h00, 8'h7D, 8'h02);     // 01 - 1 = 00 (nZ)
            `_TEST_ALU_RMW_ABSX7(8'hDE, 8'h00, 0, 8'hFF, 8'h7D, 8'h80);     // 00 - 1 = FF (Nz)

            $display("* DCP abs,X [DF]");

            `_TEST_ALU_RMW_ABSX6_2(8'hDF, 8'h48, 8'h42, 8'h47, 8'h7C, 8'h80);     // 42 - 47 (Nzc)
            `_TEST_ALU_RMW_ABSX6_2(8'hDF, 8'h34, 8'h33, 8'h33, 8'h7C, 8'h03);     // 33 - 33 (nZC)
            `_TEST_ALU_RMW_ABSX6_2(8'hDF, 8'h16, 8'h2B, 8'h15, 8'h7C, 8'h01);     // 2B - 15 (nzC)
            `_TEST_ALU_RMW_ABSX6_2(8'hDF, 8'h02, 8'hCD, 8'h01, 8'h7C, 8'h81);     // CD - 01 (NzC)

            `_TEST_ALU_RMW_ABSX7_2(8'hDF, 8'h48, 8'h42, 8'h47, 8'h7C, 8'h80);     // 42 - 47 (Nzc)
            `_TEST_ALU_RMW_ABSX7_2(8'hDF, 8'h34, 8'h33, 8'h33, 8'h7C, 8'h03);     // 33 - 33 (nZC)
            `_TEST_ALU_RMW_ABSX7_2(8'hDF, 8'h16, 8'h2B, 8'h15, 8'h7C, 8'h01);     // 2B - 15 (nzC)
            `_TEST_ALU_RMW_ABSX7_2(8'hDF, 8'h02, 8'hCD, 8'h01, 8'h7C, 8'h81);     // CD - 01 (NzC)
        end
    endtask

    task TEST_INC_ABSX();
        begin
            RESET_IF_ERROR();
            $display("INC abs,X [FE]");

            `_TEST_ALU_RMW_ABSX6(8'hFE, 8'hFE, 0, 8'hFF, 8'h7D, 8'h80);     // FE + 1 = FF (Nz)
            `_TEST_ALU_RMW_ABSX6(8'hFE, 8'hFF, 0, 8'h00, 8'h7D, 8'h02);     // FF + 1 = 00 (nZ)
            `_TEST_ALU_RMW_ABSX6(8'hFE, 8'h00, 0, 8'h01, 8'h7D, 8'h00);     // 00 + 1 = 01 (nz)

            `_TEST_ALU_RMW_ABSX7(8'hFE, 8'hFE, 0, 8'hFF, 8'h7D, 8'h80);     // FE + 1 = FF (Nz)
            `_TEST_ALU_RMW_ABSX7(8'hFE, 8'hFF, 0, 8'h00, 8'h7D, 8'h02);     // FF + 1 = 00 (nZ)
            `_TEST_ALU_RMW_ABSX7(8'hFE, 8'h00, 0, 8'h01, 8'h7D, 8'h00);     // 00 + 1 = 01 (nz)
        end
    endtask

    task TEST_JSR();
        begin
            RESET_IF_ERROR();
            $display("JSR abs [20]");

            `_TEST_JSR;
            `_TEST_JSR;
            `_TEST_JSR;
            `_TEST_JSR;
            `_TEST_JSR;
            `_TEST_JSR;
            `_TEST_JSR;
            `_TEST_JSR;
        end
    endtask

    task TEST_RTI();
        begin
            RESET_IF_ERROR();
            $display("RTI [40]");

            `_TEST_RTI;
            `_TEST_RTI;
            `_TEST_RTI;
            `_TEST_RTI;
            `_TEST_RTI;
            `_TEST_RTI;
            `_TEST_RTI;
            `_TEST_RTI;
        end
    endtask

    task TEST_RTS();
        begin
            RESET_IF_ERROR();
            $display("RTS [60]");

            `_TEST_RTS;
            `_TEST_RTS;
            `_TEST_RTS;
            `_TEST_RTS;
            `_TEST_RTS;
            `_TEST_RTS;
            `_TEST_RTS;
            `_TEST_RTS;
        end
    endtask

    task TEST_BRK();
        begin
            RESET_IF_ERROR();
            $display("BRK [00]");

            `_TEST_BRK;
            `_TEST_BRK;
            `_TEST_BRK;
            `_TEST_BRK;
            `SET_FLAG_I(0);
            `_TEST_BRK;
            `_TEST_BRK;
            `_TEST_BRK;
            `_TEST_BRK;
        end
    endtask

    initial begin
        TEST_CLC_SEC();
        TEST_CLI_SEI();
        TEST_CLV();
        TEST_CLD_SED();

        TEST_Txx();

        TEST_ORA_IMM();
        TEST_AND_IMM();
        TEST_EOR_IMM();
        TEST_ADC_IMM();
        TEST_LDx_IMM();
        TEST_CPx_IMM(8'hA9, 8'hC9, "CMP # [C9]");
        TEST_CPx_IMM(8'hA2, 8'hE0, "CPX # [E0]");
        TEST_CPx_IMM(8'hA0, 8'hC0, "CPY # [C0]");
        TEST_SBC_IMM();
        TEST_SBX_IMM();
        TEST_ASL_A();
        TEST_ROL_A();
        TEST_LSR_A();
        TEST_ROR_A();
        TEST_DEx();
        TEST_INx();

        TEST_BIT_ZPG();
        TEST_ORA_ZPG();
        TEST_AND_ZPG();
        TEST_EOR_ZPG();
        TEST_ADC_ZPG();
        TEST_STx_ZPG();
        TEST_LDx_ZPG();
        TEST_CPx_ZPG();
        TEST_SBC_ZPG();
        TEST_ASL_ZPG();
        TEST_ROL_ZPG();
        TEST_LSR_ZPG();
        TEST_ROR_ZPG();
        TEST_DEC_ZPG();
        TEST_INC_ZPG();

        TEST_BIT_ABS();
        TEST_ORA_ABS();
        TEST_AND_ABS();
        TEST_EOR_ABS();
        TEST_ADC_ABS();
        TEST_STx_ABS();
        TEST_LDx_ABS();
        TEST_CPx_ABS();
        TEST_SBC_ABS();
        TEST_ASL_ABS();
        TEST_ROL_ABS();
        TEST_LSR_ABS();
        TEST_ROR_ABS();
        TEST_DEC_ABS();
        TEST_INC_ABS();

        TEST_ORA_ZPX();
        TEST_AND_ZPX();
        TEST_EOR_ZPX();
        TEST_ADC_ZPX();
        TEST_STx_ZPX();
        TEST_LDx_ZPX();
        TEST_CMP_ZPX();
        TEST_SBC_ZPX();
        TEST_ASL_ZPX();
        TEST_ROL_ZPX();
        TEST_LSR_ZPX();
        TEST_ROR_ZPX();
        TEST_DEC_ZPX();
        TEST_INC_ZPX();

        TEST_ORA_INDX();
        TEST_AND_INDX();
        TEST_EOR_INDX();
        TEST_ADC_INDX();
        TEST_STA_INDX();
        TEST_LDA_INDX();
        TEST_CMP_INDX();
        TEST_SBC_INDX();

        TEST_PHA();
        TEST_PHP();
        TEST_PLA();
        TEST_PLP();

        TEST_JMP_ABS();
        TEST_JMP_IND();

        TEST_BPL_BMI();
        TEST_BVC_BVS();
        TEST_BCC_BCS();
        TEST_BNE_BEQ();

        TEST_ORA_INDY();
        TEST_AND_INDY();
        TEST_EOR_INDY();
        TEST_ADC_INDY();
        TEST_STA_INDY();
        TEST_LDA_INDY();
        TEST_CMP_INDY();
        TEST_SBC_INDY();

        TEST_ORA_ABSY();
        TEST_AND_ABSY();
        TEST_EOR_ABSY();
        TEST_ADC_ABSY();
        TEST_STA_ABSY();
        TEST_LDA_ABSY();
        TEST_CMP_ABSY();
        TEST_SBC_ABSY();

        TEST_ORA_ABSX();
        TEST_AND_ABSX();
        TEST_EOR_ABSX();
        TEST_ADC_ABSX();
        TEST_STA_ABSX();
        TEST_LDx_ABSX();
        TEST_CMP_ABSX();
        TEST_SBC_ABSX();
        TEST_ASL_ABSX();
        TEST_ROL_ABSX();
        TEST_LSR_ABSX();
        TEST_ROR_ABSX();
        TEST_DEC_ABSX();
        TEST_INC_ABSX();

        TEST_BRK();
        TEST_JSR();
        TEST_RTI();
        TEST_RTS();

        $finish;
    end

endmodule
