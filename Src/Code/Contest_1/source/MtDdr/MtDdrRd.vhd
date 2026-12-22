-------------------------------------------------------------------------------------------------------
-- Copyright (c) 2026, Design Gateway Co., Ltd.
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
-- Filename     MtDdrRd.vhd
-- Title        AXI4-Master DDR Read Controller
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      1.01
-- Author       C.Parama
-- Date         2026/12/11
-- Remark       Clean code

-- Version      1.00
-- Author 		C.Parinthorn
-- Date         2026/07/31
-- Remark       Update from Avalon to AXI4
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity MtDdrRd Is
	Port
	(
		RstB					: in	std_logic;							-- Reset (Active low)
		Clk						: in	std_logic;							-- PS clock 150 MHz

		-- Read Command FIFO - Read interface
		D2UCmdFfEmpty			: in	std_logic;
		D2UCmdFfRdEn			: out	std_logic;
		D2UCmdFfRdData			: in	std_logic_vector( 21 downto 0 );

		-- Read Data FIFO - Write interface
		D2UDataFfWrEn			: out	std_logic;
		D2UDataFfWrData			: out	std_logic_vector( 63 downto 0 );
		D2UDataFfWrCnt			: in	std_logic_vector( 15 downto 0 );

		-- AXI4 Read Address
		MtArId					: out	std_logic_vector( 3 downto 0 );
		MtArAddr				: out	std_logic_vector( 28 downto 0 );
		MtArLen					: out	std_logic_vector( 7 downto 0 );
		MtArSize				: out	std_logic_vector( 2 downto 0 );
		MtArBurst				: out	std_logic_vector( 1 downto 0 );
		MtArLock				: out	std_logic_vector( 0 downto 0 );
		MtArValid				: out	std_logic;
		MtArReady				: in	std_logic;

		-- AXI4 Read data
		MtRId					: in	std_logic_vector( 3 downto 0 );
		MtRData					: in	std_logic_vector( 63 downto 0 );
		MtRResp					: in	std_logic_vector( 1 downto 0 );
		MtRLast					: in	std_logic;
		MtRValid				: in	std_logic;
		MtRReady				: out	std_logic
	);
End Entity MtDdrRd;

Architecture rtl Of MtDdrRd Is

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	type	MtStateType is
						(
							stIdle			,
							stChkFfRdy		,
							stRdCmdFf		,
							stGenReq
						);
	signal	rMtState			: MtStateType;						-- Read State

	signal	rCmdFfRdEn			: std_logic;						-- Asserted to read command from FIFO

	-- AXI4 Read Address I/F
	signal 	rMtArValid			: std_logic;						-- Read Address Valid

	-- Internal Signal
	signal	rPendReqCnt			: std_logic_vector( 7 downto 0 );	-- Count number of request but not completely received
	signal	wDataFfWrCnt		: std_logic_vector( 15 downto 0 );	-- Actual size of FIFO after computing the data requested but still not received

Begin

----------------------------------------------------------------------------------
-- Output Assignment
----------------------------------------------------------------------------------

	-- D2UCmdFf I/F
	D2UCmdFfRdEn					<= rCmdFfRdEn;

	-- D2UDataFf I/F
	D2UDataFfWrData(63 downto 0)	<= MtRData(63 downto 0);
	D2UDataFfWrEn					<= MtRValid;

	-- AXI4 Read Address I/F
	MtArAddr(28 downto 7)			<= D2UCmdFfRdData(21 downto 0); -- Data keeps same value after asserting RdEn
	MtArAddr(6 downto 0)			<= (others=>'0');				-- Always align 16x64 bit = 128 byte unit (1 burst size)
	MtArValid						<= rMtArValid;					-- Command request to DDR
	MtArId(3 downto 0)				<= "0000";
	MtArLen(7 downto 0)				<= x"0F";						-- 15 + 1 = 16 transfer per burst
	MtArSize(2 downto 0)			<= "011";						-- 2^3 = 8 bytes (64 bits) per transfer
	MtArBurst(1 downto 0)			<= "01";						-- Incrementing burst
	MtArLock(0 downto 0)			<= "0";							-- Normal access

	-- AXI4 Read Data I/F
	MtRReady						<= '1';

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------

	-- Read State
	u_rMtState : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtState		<= stIdle;
			else
				case ( rMtState ) is
					-- Wait for new request
					when stIdle		=>
						-- New command request is detected
						if ( D2UCmdFfEmpty='0' ) then
							rMtState	<= stChkFfRdy;
						else
							rMtState	<= stIdle;
						end if;

					-- Check free size of FIFO
					when stChkFfRdy	=>
						-- D2URdFf has room for 2 bursts: write count < 96 of 127
						-- (bits 6:5 not both 1, upper bits padded with 1) and
						if ( wDataFfWrCnt(15 downto 5)/=("111"&x"FF") ) then
							rMtState	<= stRdCmdFf;
						else
							rMtState	<= stChkFfRdy;
						end if;

					-- Read command from FIFO
					when stRdCmdFf	=>
						rMtState	<= stGenReq;

					-- Generate request to DDR
					when stGenReq	=>
						-- Request already accepted
						if ( rMtArValid='1' and MtArReady='1' ) then
							rMtState	<= stIdle;
						else
							rMtState	<= stGenReq;
						end if;

				end case;
			end if;
		end if;
	End Process u_rMtState;

	-- Read user command from FIFO
	u_rCmdFfRdEn : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rCmdFfRdEn		<= '0';
			else
				-- This state is valid for one clock cycle,
				-- so only one command is read.
				if ( rMtState=stRdCmdFf ) then
					rCmdFfRdEn	<= '1';
				else
					rCmdFfRdEn	<= '0';
				end if;
			end if;
		end if;
	End Process u_rCmdFfRdEn;

	-- Send request to DDR
	u_rMtArValid : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtArValid		<= '0';
			else
				if ( rMtState=stGenReq ) then
					-- Request already accepted
					if ( rMtArValid='1' and MtArReady='1' ) then
						rMtArValid		<= '0';
					-- Send new request
					else
						rMtArValid		<= '1';
					end if;
				else
					rMtArValid		<= '0';
				end if;
			end if;
		end if;
	End Process u_rMtArValid;

	-- Used to calculate the reserved FIFO size for the data requested but still not received
	u_rPendReqCnt :	Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rPendReqCnt(7 downto 0)	<= (others=>'0');
			else
				-- Send new command request
				if ( rMtArValid='1' and MtArReady='1' ) then
					-- Receive all data from the request
					if ( MtRLast='1' and MtRValid='1' ) then
						rPendReqCnt(7 downto 0)		<= rPendReqCnt(7 downto 0);
					else
						rPendReqCnt(7 downto 0)		<= rPendReqCnt(7 downto 0) + 1;
					end if;
				-- Receive all data from the request
				elsif ( MtRLast='1' and MtRValid='1' ) then
					rPendReqCnt(7 downto 0)		<= rPendReqCnt(7 downto 0) - 1;
				else
					rPendReqCnt(7 downto 0)		<= rPendReqCnt(7 downto 0);
				end if;
			end if;
		end if;

	End Process u_rPendReqCnt;

	-- Actual FIFO count computed from the FIFO count and the data request size but still not received
	-- 1 request (rPendReqCnt) = 128 bytes -> Reserve 16 words of 64-bit data slot in FIFO
	wDataFfWrCnt(15 downto 4)	<= D2UDataFfWrCnt(15 downto 4) + ("0000" & rPendReqCnt(7 downto 0));
	wDataFfWrCnt(3 downto 0)	<= D2UDataFfWrCnt(3 downto 0);

End Architecture rtl;
