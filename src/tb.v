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


module UM6507_ALU_tb();
    wire [7:0] OUT;
    wire V_OUT, HC_OUT, C_OUT;
    reg  [7:0] DB, ADL, SB;
    reg  nDB_ADD, ADL_ADD, ZERO_ADD, AND, OR, XOR, LSR, C_IN, CLK;

    UM6507_ALU alu(OUT, V_OUT, HC_OUT, C_OUT, DB, ADL, SB, nDB_ADD, ADL_ADD, ZERO_ADD, AND, OR, XOR, LSR, C_IN, CLK);

    task RESET();
        begin
            DB = 0; ADL = 0; SB = 0;
            nDB_ADD = 0; ADL_ADD = 0; ZERO_ADD = 0; AND = 0; OR = 0; XOR = 0; LSR = 0; C_IN = 0; CLK = 1;
        end
    endtask

    task TEST(input [7:0] R_OUT, input R_V, R_HC, R_C);
        begin
            #5 CLK = 0;
            #5 if (OUT != R_OUT || V_OUT != R_V || HC_OUT != R_HC || C_OUT != R_C)
                $display("FAILED: expected %X/%b/%b/%b result %X/%b/%b/%b",
                    R_OUT, R_V, R_HC, R_C, OUT, V_OUT, HC_OUT, C_OUT);
            CLK = 1;
        end
    endtask

    task TEST_AND();
        begin
            $display("Testing AND");
            RESET(); AND = 1;
            DB = 8'h73; SB = 8'h73; TEST(8'h73, 0, 0, 0);
            DB = 8'h55; SB = 8'hAA; TEST(8'h00, 0, 0, 0);
            DB = 8'hFF; SB = 8'h55; TEST(8'h55, 0, 0, 0);
        end
    endtask

    // TODO: test all ALU operations
    initial begin
        TEST_AND();
    end

endmodule


module CPU_TOP_tb();
    reg  RST, RDY, CLK;
    wire RW;
    reg  [7:0] DB;
    wire [15:0] ADDRESS, PC;
    wire [7:0] IR, DB_OUT, SB_BUS, ADL_BUS, ADH_BUS;
    wire [7:0] ALU_OUT; //, DAA_OUT;
//    wire [7:0] S_OUT, X_OUT, Y_OUT, A_OUT, P_OUT;
    wire [5:0] T;
    wire INC_PC, SB_DB;
    wire ADL_ADD, ADD_ADL, DL_ADH, DL_ADL;
//    wire BTKN, nBFW;
//    wire S_SB, SB_S, S_ADL;
//    wire SB_Y, SB_X, Y_SB, X_SB;
//    wire TA, TM, TW, RMW;
    wire C_IN, C_OUT, PXC; //, HC_OUT, DAA, DSA;
    wire ZERO_ADD, ZERO_ADH;

    reg [7:0] mem [0:767];

    UM6507_TOP cpu(RW, ADDRESS, DB_OUT, DB, RDY, CLK, RST
        , PC
//        , S_OUT, X_OUT, Y_OUT, A_OUT, P_OUT
        , IR, SB_BUS, ADL_BUS, ADH_BUS
        , ALU_OUT //DAA_OUT,
        , T
        , INC_PC, SB_DB
        , ADL_ADD, ADD_ADL, DL_ADH, DL_ADL
//        , BTKN, nBFW
//        , S_SB, SB_S, S_ADL
//        , SB_Y, SB_X, Y_SB, X_SB
//        , TA, TM, TW, RMW
        , C_IN, C_OUT, PXC //, HC_OUT, DAA, DSA
        , ZERO_ADD, ZERO_ADH
    );

    always #5 CLK = ~CLK;

    always @ (posedge CLK)
        if (RW)
            DB <= ADDRESS == 16'hFFFF ? 8'h02 :
                  ADDRESS == 16'hFFFE ? 8'h00 :
                  ADDRESS == 16'hFFFD ? 8'h00 :
                  ADDRESS == 16'hFFFC ? 8'h00 :
                  mem[ADDRESS[9:0]];
        else
            mem[ADDRESS[9:0]] <= DB_OUT;

    initial begin
        $readmemh("loads.mem", mem);

        RST = 1; RDY = 1; CLK = 1; #10; RST = 0;

//        #120; RDY = 0; #40; RDY = 1;

        #200

        $finish;
    end

endmodule


module CPU_RESET_tb();
    reg  RST, CLK;
    wire RW;
    reg  [7:0] DB;
    wire [15:0] ADDRESS, PC;
    wire [7:0] IR, DB_OUT, SB_BUS, ADL_BUS, ADH_BUS;
    wire [7:0] ALU_OUT; //, DAA_OUT;
    wire [7:0] S_OUT, X_OUT, Y_OUT, A_OUT, P_OUT;
    wire [5:0] T;
    wire INC_PC, SB_DB;
    wire ADL_ADD, ADD_ADL;
//    wire BTKN, nBFW;
//    wire S_SB, SB_S, S_ADL;
//    wire SB_Y, SB_X, Y_SB, X_SB;
//    wire TA, TM, TW, RMW;
    wire C_IN, C_OUT, PXC; //, HC_OUT, DAA, DSA;
    wire ZERO_ADD;

    UM6507_TOP cpu(RW, ADDRESS, DB_OUT, DB, 1, CLK, RST
        , PC
        , S_OUT, X_OUT, Y_OUT, A_OUT, P_OUT
        , IR, SB_BUS, ADL_BUS, ADH_BUS
        , ALU_OUT //DAA_OUT,
        , T
        , INC_PC, SB_DB
        , ADL_ADD, ADD_ADL
//        , BTKN, nBFW
//        , S_SB, SB_S, S_ADL
//        , SB_Y, SB_X, Y_SB, X_SB
//        , TA, TM, TW, RMW
        , C_IN, C_OUT, PXC //, HC_OUT, DAA, DSA
        , ZERO_ADD
    );

    always #5 CLK = ~CLK;

    initial begin
        DB = 8'hEA; CLK = 0; RST = 0; #82

        RST = 1; #50; RST = 0;

        #200

        $finish;
    end

endmodule