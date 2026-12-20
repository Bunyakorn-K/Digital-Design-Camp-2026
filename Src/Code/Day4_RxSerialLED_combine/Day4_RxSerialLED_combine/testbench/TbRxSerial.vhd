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
-- Filename     TbRxSerial.vhd
-- Title        Test RxSerial
--
-- Company      Design Gateway Co., Ltd.
-- Project      
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      1.00
-- Author       U.Patheera
-- Date         2019/12/13
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;
USE STD.TEXTIO.ALL;

Entity TbRxSerial Is
End Entity TbRxSerial;

Architecture HTWTestBench Of TbRxSerial Is

--------------------------------------------------------------------------------------------
-- Constant Declaration
--------------------------------------------------------------------------------------------

	constant	tClk			: time := 10 ns;
	
-------------------------------------------------------------------------
-- Component Declaration
-------------------------------------------------------------------------
	
	Component RxSerial Is
	Port(
		RstB		: in	std_logic;
		Clk			: in	std_logic;
		
		SerDataIn	: in	std_logic;
		
		RxFfFull	: in	std_logic;
		RxFfWrData	: out	std_logic_vector( 7 downto 0 );
		RxFfWrEn	: out	std_logic
	);
	End Component RxSerial;
	
-------------------------------------------------------------------------
-- Signal Declaration
-------------------------------------------------------------------------
	
	signal	TM			: integer	range 0 to 65535;
	
	signal	RstB		: std_logic;
	signal	Clk			: std_logic;
	signal	SerDataIn	: std_logic;
	signal	RxFfFull	: std_logic;
	signal	RxFfWrData	: std_logic_vector( 7 downto 0 );
	signal	RxFfWrEn	: std_logic;

	-- Monitor signals for self-checking
	signal	rClrMon		: std_logic := '0';
	signal	rWrSeen		: std_logic := '0';
	signal	rWrCnt		: integer	:= 0;
	signal	rLastWrData	: std_logic_vector( 7 downto 0 ) := (others => '0');
	
Begin

----------------------------------------------------------------------------------
-- Concurrent signal
----------------------------------------------------------------------------------
	
	u_RstB : Process
	Begin
		RstB	<= '0';
		wait for 20*tClk;
		RstB	<= '1';
		wait;
	End Process u_RstB;

	u_Clk : Process
	Begin
		Clk		<= '1';
		wait for tClk/2;
		Clk		<= '0';
		wait for tClk/2;
	End Process u_Clk;
	
	u_RxSerial : RxSerial 
	Port map
	(
		RstB		=> RstB			,	
		Clk			=> Clk			,
		SerDataIn	=> SerDataIn	,	
		RxFfFull	=> RxFfFull	    ,
		RxFfWrData	=> RxFfWrData	,
		RxFfWrEn	=> RxFfWrEn	
	);

	-- Monitor process to capture 1-clock RxFfWrEn pulse
	u_Monitor : Process (Clk)
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB = '0' or rClrMon = '1' ) then
				rWrSeen		<= '0';
				rWrCnt		<= 0;
				rLastWrData	<= (others => '0');
			elsif ( RxFfWrEn = '1' ) then
				rWrSeen		<= '1';
				rWrCnt		<= rWrCnt + 1;
				rLastWrData	<= RxFfWrData;
			end if;
		end if;
	End Process u_Monitor;
	
-------------------------------------------------------------------------
-- Testbench
-------------------------------------------------------------------------

	u_Test : Process
		variable	iSerData	: std_logic_vector( 9 downto 0 );

		procedure ClearMonitor is
		begin
			rClrMon <= '1';
			wait until rising_edge(Clk);
			rClrMon <= '0';
			wait until rising_edge(Clk);
		end procedure;

		-- Procedure ช่วยส่ง 1 เฟรม UART
		procedure SendByte (
			constant dataByte  : in std_logic_vector( 7 downto 0 );
			constant stopBit   : in std_logic;
			constant bitPeriod : in time
		) is
		begin
			wait until rising_edge( Clk );
			iSerData := stopBit & dataByte & '0';
			for i in 0 to 9 loop
				SerDataIn <= iSerData(0);
				wait for bitPeriod;
				wait until rising_edge( Clk );
				iSerData := '1' & iSerData( 9 downto 1 );
			end loop;
			SerDataIn <= '1';
		end procedure;

		procedure SendAndCheck (
			constant tmId      : in integer;
			constant byteIdx   : in integer;
			constant dataByte  : in std_logic_vector( 7 downto 0 );
			constant stopBit   : in std_logic;
			constant bitPeriod : in time;
			constant expWrEn   : in std_logic
		) is
		begin
			ClearMonitor;
			SendByte( dataByte, stopBit, bitPeriod );
			wait for 50*tClk;

			if ( expWrEn = '1' ) then
				Assert ( rWrSeen = '1' )
					Report "ERROR [TM=" & integer'image(tmId) & "] Byte=" & integer'image(byteIdx) &
					       " : RxFfWrEn did not pulse!"
					Severity Failure;

				Assert ( rWrCnt = 1 )
					Report "ERROR [TM=" & integer'image(tmId) & "] Byte=" & integer'image(byteIdx) &
					       " : Expected 1 WrEn pulse, got " & integer'image(rWrCnt)
					Severity Failure;

				Assert ( rLastWrData = dataByte )
					Report "ERROR [TM=" & integer'image(tmId) & "] Byte=" & integer'image(byteIdx) &
					       " : Data mismatch!"
					Severity Failure;
			else
				Assert ( rWrSeen = '0' )
					Report "ERROR [TM=" & integer'image(tmId) & "] Byte=" & integer'image(byteIdx) &
					       " : RxFfWrEn should stay '0' but pulsed!"
					Severity Failure;
			end if;
		end procedure;

	Begin
		-------------------------------------------
		-- TM=0 : Reset
		-------------------------------------------
		TM <= 0; wait for 1 ns;
		Report "TM=" & integer'image(TM); 
		SerDataIn	<= '1';
		RxFfFull	<= '0';
		wait for 30*tClk;

		-------------------------------------------
		-- TM=1 : Check counter value (0xA5 @ 868*tClk)
		-------------------------------------------	
		TM <= 1; wait for 1 ns;
		Report "TM=" & integer'image(TM); 

		SendAndCheck( 1, 0, x"A5", '1', 868*tClk, '1' );
		
		-------------------------------------------
		-- TM=2 : Normal Receive (0xA5, 0xFF, 0x00) @ 868*tClk
		-------------------------------------------		
		TM <= 2; wait for 1 ns;
		Report "TM=" & integer'image(TM);
		
		SendAndCheck( 2, 0, x"A5", '1', 868*tClk, '1' );
		SendAndCheck( 2, 1, x"FF", '1', 868*tClk, '1' );
		SendAndCheck( 2, 2, x"00", '1', 868*tClk, '1' );
		
		-------------------------------------------
		-- TM=3 : Stop Bit = '0' (Framing Error) -> RxFfWrEn Must Stay '0'
		-------------------------------------------		
		TM <= 3; wait for 1 ns;
		Report "TM=" & integer'image(TM);		
		
		SendAndCheck( 3, 0, x"5A", '0', 868*tClk, '0' );
		
		-------------------------------------------
		-- TM=4 : RxFfFull = '1' -> RxFfWrEn Must Stay '0'
		-------------------------------------------		
		TM <= 4; wait for 1 ns;
		Report "TM=" & integer'image(TM);
		
		RxFfFull <= '1';
		SendAndCheck( 4, 0, x"35", '1', 868*tClk, '0' );
		RxFfFull <= '0';

		--------------------------------------------------------
		TM <= 255; wait for 1 ns;
		wait for 20*tClk;
		Report "##### ALL TESTS PASSED - End Simulation #####" Severity Failure;		
		wait;
		
	End Process u_Test;

End Architecture HTWTestBench;
