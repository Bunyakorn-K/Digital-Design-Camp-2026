-------------------------------------------------------------------------------------------------------
-- Copyright (c) 2017, Design Gateway Co., Ltd.
-- All rights reserved.
--
-- Redistribution and use in source and binary forms, with or without modification,
-- are permitted provided that the following conditions are met:
-- 1. Redistributions of source code must retain the above copyright notice,
-- this list of conditions and the following disclaimer.
--
-- 2. Redistributions in binary form must reproduce the above copyright notice,
-- this list of conditions and the following disclaimer in the documentation
-- and/or other materials provided with the distribution.
--
-- 3. Neither the name of the copyright holder nor the names of its contributors
-- may be used to endorse or promote products derived from this software
-- without specific prior written permission.
--
-- THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
-- ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO,
-- THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED.
-- IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT,
-- INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
-- PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
-- HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
-- OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE,
-- EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
-------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
-- Filename     TbUARTFIFO.vhd
-- Title        Test UARTFIFO
--
-- Company      Design Gateway Co., Ltd.
-- Project      
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      1.00
-- Author       Bunyakorn K.
-- Date         2026/12/20
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;
USE STD.TEXTIO.ALL;

Entity TbUARTFIFO Is
End Entity TbUARTFIFO;

Architecture HTWTestBench Of TbUARTFIFO Is

--------------------------------------------------------------------------------------------
-- Constant Declaration
--------------------------------------------------------------------------------------------

	constant	tClk50			: time := 20 ns;		-- 50 MHz Input Clock
	constant	tClk			: time := 10 ns;		-- 100 MHz System Clock
	constant	cBitPeriod		: time := 868*tClk;		-- 115200 bps (8.68 us)

	type tByteArray is array (natural range <>) of std_logic_vector( 7 downto 0 );
	constant	cTestData		: tByteArray := (
		x"41",	-- 'A'
		x"55",	-- 'U'
		x"30",	-- '0'
		x"FF",	-- all ones
		x"00"	-- all zeros
	);

-------------------------------------------------------------------------
-- Component Declaration
-------------------------------------------------------------------------

	Component UARTFIFO Is
	Port(
		RstB		: in	std_logic;
		Button		: in	std_logic;
		Clk50		: in	std_logic;
		
		TxSerData	: out	std_logic;
		RxSerData	: in	std_logic;
		RESERVED	: in	std_logic_vector( 1 downto 0 )
	);
	End Component UARTFIFO;

-------------------------------------------------------------------------
-- Signal Declaration
-------------------------------------------------------------------------

	signal	TM				: integer	range 0 to 65535;

	signal	RstB			: std_logic;
	signal	Button			: std_logic;
	signal	Clk50			: std_logic;
	signal	TxSerData		: std_logic;
	signal	RxSerData		: std_logic;
	signal	RESERVED		: std_logic_vector( 1 downto 0 );

	-- Monitor signals for self-checking
	signal	rCheckNoEarlyTx	: std_logic := '0';
	signal	rEarlyTxErr		: std_logic := '0';

Begin

----------------------------------------------------------------------------------
-- Concurrent signal
----------------------------------------------------------------------------------

	u_RstB : Process
	Begin
		RstB	<= '0';
		wait for 25*tClk50;		-- 500 ns
		RstB	<= '1';
		wait;
	End Process u_RstB;

	u_Clk50 : Process
	Begin
		Clk50	<= '1';
		wait for tClk50/2;
		Clk50	<= '0';
		wait for tClk50/2;
	End Process u_Clk50;

	u_UARTFIFO : UARTFIFO
	Port map
	(
		RstB		=> RstB			,
		Button		=> Button		,
		Clk50		=> Clk50		,
		TxSerData	=> TxSerData	,
		RxSerData	=> RxSerData	,
		RESERVED	=> RESERVED
	);

	-- Monitor process: เช็กว่าห้ามมีข้อมูลส่งออก TxSerData ก่อนกดปุ่ม Button
	u_EarlyTxMon : Process (TxSerData)
	Begin
		if ( rCheckNoEarlyTx = '1' and TxSerData = '0' ) then
			rEarlyTxErr <= '1';
			Assert ( false )
				Report "ERROR [TM=" & integer'image(TM) & "] : TxSerData dropped to '0' BEFORE Button (Key1) was pressed!"
				Severity Failure;
		end if;
	End Process u_EarlyTxMon;

-------------------------------------------------------------------------
-- Testbench
-------------------------------------------------------------------------

	u_Test : Process
		variable	iSerData	: std_logic_vector( 9 downto 0 );
		variable	vRxByte		: std_logic_vector( 7 downto 0 );
		variable	vOk			: boolean;

		-- Procedure ส่ง 1 เฟรม UART เข้า RxSerData
		procedure SendByte (
			constant dataByte  : in std_logic_vector( 7 downto 0 );
			constant bitPeriod : in time
		) is
		begin
			wait until rising_edge( Clk50 );
			iSerData := '1' & dataByte & '0';	-- Stop(1) & Data(8) & Start(0)
			for i in 0 to 9 loop
				RxSerData <= iSerData(0);
				wait for bitPeriod;
				iSerData := '1' & iSerData( 9 downto 1 );
			end loop;
			RxSerData <= '1';
		end procedure;

		-- Procedure รับ 1 เฟรม UART จาก TxSerData พร้อม Timeout
		procedure RecvByte (
			variable dataByte  : out std_logic_vector( 7 downto 0 );
			variable ok        : out boolean;
			constant bitPeriod : in  time
		) is
		begin
			ok := true;
			if ( TxSerData /= '0' ) then
				wait until TxSerData = '0' for 500 us;
			end if;

			if ( TxSerData /= '0' ) then
				ok := false;
				dataByte := (others => 'X');
				return;
			end if;

			-- เลื่อนไปกลางบิตแรก (1.5 bit period จากขอบ Start bit)
			wait for bitPeriod + (bitPeriod / 2);
			for i in 0 to 7 loop
				dataByte(i) := TxSerData;
				wait for bitPeriod;
			end loop;

			Assert ( TxSerData = '1' )
				Report "WARNING [TM=" & integer'image(TM) & "] : Stop bit is not '1'!"
				Severity Warning;
		end procedure;

	Begin
		-------------------------------------------
		-- TM=0 : Reset & Wait PLL Lock
		-------------------------------------------
		TM <= 0; wait for 1 ns;
		Report "TM=" & integer'image(TM);
		Button			<= '1';
		RxSerData		<= '1';
		RESERVED		<= "00";
		rCheckNoEarlyTx	<= '0';
		wait for 10 us;

		-------------------------------------------
		-- TM=1 : Send Bytes into FIFO (Must NOT transmit before Button press)
		-------------------------------------------
		TM <= 1; wait for 1 ns;
		Report "TM=" & integer'image(TM);
		rCheckNoEarlyTx <= '1';

		for idx in cTestData'range loop
			SendByte( cTestData(idx), cBitPeriod );
			wait for 2*cBitPeriod;
		end loop;

		wait for 50 us;
		rCheckNoEarlyTx <= '0';

		-------------------------------------------
		-- TM=2 : Press Button (Key1) to start TX
		-------------------------------------------
		TM <= 2; wait for 1 ns;
		Report "TM=" & integer'image(TM);
		Button <= '0';
		wait for 2 us;			-- ให้ผ่าน Debounce (rButtonCnt(4) ≈ 160 ns @ 100MHz)
		Button <= '1';

		-------------------------------------------
		-- TM=3 : Receive & Check All Bytes
		-------------------------------------------
		TM <= 3; wait for 1 ns;
		Report "TM=" & integer'image(TM);

		for idx in cTestData'range loop
			RecvByte( vRxByte, vOk, cBitPeriod );

			Assert ( vOk )
				Report "ERROR [TM=" & integer'image(TM) & "] Byte=" & integer'image(idx) &
				       " : TIMEOUT waiting for TxSerData!"
				Severity Failure;

			Assert ( vRxByte = cTestData(idx) )
				Report "ERROR [TM=" & integer'image(TM) & "] Byte=" & integer'image(idx) &
				       " : Data mismatch! Expected=0x" & to_hstring(cTestData(idx)) &
				       " Got=0x" & to_hstring(vRxByte)
				Severity Failure;

			Report "PASS  [TM=" & integer'image(TM) & "] Byte=" & integer'image(idx) &
			       " : matched 0x" & to_hstring(vRxByte);
		end loop;

		--------------------------------------------------------
		TM <= 255; wait for 1 ns;
		wait for 20*tClk;
		Report "##### ALL TESTS PASSED - End Simulation #####" Severity Failure;
		wait;

	End Process u_Test;

End Architecture HTWTestBench;
