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
-- Filename     MtDdrWr.vhd
-- Title        AXI4-Master DDR Write Controller
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      1.02
-- Author       C.Parama
-- Date         2026/12/11
-- Remark       Clean code

-- Version      1.01
-- Author       C.Parinthorn
-- Date         2026/07/31
-- Remark       Update from Avalon to AXI4


-- Version      1.00
-- Author       B.Attapon
-- Date         2017/11/21
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity MtDdrWr Is
	Port
	(
		RstB					: in	std_logic;							-- Reset (Active low)
		Clk						: in	std_logic;							-- PS clock 150 MHz

		-- Write Command FIFO - Read interface
		U2DCmdFfEmpty			: in	std_logic;
		U2DCmdFfRdEn			: out	std_logic;
		U2DCmdFfRdData			: in	std_logic_vector( 21 downto 0 );

		-- Write Data FIFO - Read interface
		U2DDataFfRdEn			: out	std_logic;
		U2DDataFfRdData			: in	std_logic_vector( 63 downto 0 );
		U2DDataFfRdCnt			: in	std_logic_vector( 15 downto 0 );

		-- Master AXI4 Write Address
		MtAwId					: out	std_logic_vector( 3 downto 0 );
		MtAwAddr				: out	std_logic_vector( 28 downto 0 );
		MtAwLen					: out	std_logic_vector( 7 downto 0 );
		MtAwSize				: out	std_logic_vector( 2 downto 0 );
		MtAwBurst				: out	std_logic_vector( 1 downto 0 );
		MtAwLock				: out	std_logic_vector( 0 downto 0 );
		MtAwValid				: out	std_logic;
		MtAwReady				: in	std_logic;

		-- Master AXI4 Write Data
		MtWData					: out	std_logic_vector( 63 downto 0 );
		MtWStrb					: out	std_logic_vector( 7 downto 0 );
		MtWLast					: out	std_logic;
		MtWValid				: out	std_logic;
		MtWReady				: in	std_logic;

		-- Master AXI4 Write Response
		MtBId					: in	std_logic_vector( 3 downto 0 );
		MtBResp					: in	std_logic_vector( 1 downto 0 );
		MtBValid				: in	std_logic;
		MtBReady				: out	std_logic
	);
End Entity MtDdrWr;

Architecture rtl Of MtDdrWr Is

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	type	MtStateType is
						(
							stIdle			,
							stGenReq		,
							stWrTrans
						);
	signal	rMtState			: MtStateType;						-- Write State

	-- Command FIFO interface
	signal	wCmdFfRdEn			: std_logic;						-- Asserted to read user command from FIFO

	-- Master AXI4 Write Address
	signal	rMtAwValid			: std_logic;						-- Write Address Valid

	-- Master AXI4 Write Data
	signal	rMtWValid			: std_logic;						-- Write Data Valid
	signal	rMtWLast			: std_logic;						-- End of write burst

	-- Write internal controller
	signal	r1stRdEn			: std_logic;						-- 1st pulse to read Fifo
	signal	wDataFfRdEn			: std_logic;
	signal	rWrBurstCnt			: std_logic_vector( 3 downto 0 );	-- Burst counter, 16 beats

Begin

----------------------------------------------------------------------------------
-- Output Assignment
----------------------------------------------------------------------------------

	-- Write Command FIFO - Read interface
	U2DCmdFfRdEn			<= wCmdFfRdEn;

	-- Write Data FIFO - Read interface
	U2DDataFfRdEn			<= wDataFfRdEn;

	-- AXI4 Write Address I/F
	MtAwAddr(28 downto 7)	<= U2DCmdFfRdData(21 downto 0);	-- Data keeps same value after asserting RdEn
	MtAwAddr(6 downto 0)	<= (others=>'0');				-- Always align 16x64 bit = 128 byte unit (1 burst size)
	MtAwValid				<= rMtAwValid;					-- Command request to DDR
	MtAwId(3 downto 0)		<= "0000";
	MtAwLen(7 downto 0)		<= x"0F";						-- 15 + 1 = 16 transfer per burst
	MtAwSize(2 downto 0)	<= "011";						-- 2^3 = 8 bytes (64 bits) per transfer
	MtAwBurst(1 downto 0)	<= "01";						-- Incrementing burst
	MtAwLock(0 downto 0)	<= "0";							-- Normal access

	-- AXI4 Write Data I/F
	MtWData(63 downto 0)	<= U2DDataFfRdData(63 downto 0);
	MtWStrb(7 downto 0)		<= x"FF";						-- All 8 bytes enable
	MtWValid				<= rMtWValid;
	MtWLast					<= rMtWLast;

	-- AXI4 Write Response I/F
	MtBReady				<= '1';							-- Always receive response

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------

	-- Write State
	u_rMtState : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtState		<= stIdle;
			else
				case ( rMtState ) is
					-- Wait for request
					when stIdle		=>
						-- Receive new command and data amount is sufficient
						if ( U2DCmdFfEmpty='0' and U2DDataFfRdCnt(15 downto 4)/=0 ) then
							rMtState	<= stGenReq;
						else
							rMtState	<= stIdle;
						end if;

					-- Generate request to DDR
					when stGenReq	=>
						-- Request already accepted
						if ( rMtAwValid='1' and MtAwReady='1' ) then
							rMtState	<= stWrTrans;
						else
							rMtState	<= stGenReq;
						end if;

					-- Transfer data
					when stWrTrans	=>
						-- End of burst
						if ( (rMtWLast='1' and MtWReady='1') ) then
							rMtState	<= stIdle;
						else
							rMtState	<= stWrTrans;
						end if;

				end case;
			end if;
		end if;
	End Process u_rMtState;

	-- Read user command from FIFO
	wCmdFfRdEn			<= '1' when ( rMtState=stIdle and U2DCmdFfEmpty='0' and
									  U2DDataFfRdCnt(15 downto 4)/=0 ) else '0';

	------------------------------------------------------------------------------
	-- Write Address

	-- Send command request to DDR
	u_rMtAwValid : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtAwValid		<= '0';
			else
				if ( wCmdFfRdEn='1' ) then
					rMtAwValid	<= '1';
				-- Command requested already accepted
				-- Optimize resource by checking only MtAwReady (not check rMtAwValid)
				elsif ( MtAwReady='1' ) then
					rMtAwValid	<= '0';
				else
					rMtAwValid	<= rMtAwValid;
				end if;
			end if;
		end if;
	End Process u_rMtAwValid;

	------------------------------------------------------------------------------
	-- Write Data
								-- Pre-read data
	wDataFfRdEn		<= '1' when ( r1stRdEn='1' or
								-- Current data is accepted, so new data can be retrived, except the last data beat
								  (rMtWValid='1' and MtWReady='1' and rMtWLast='0') ) else
					   '0';

	-- Read the first word 1 clock early, so that it is on WDATA when WVALID rises
	u_r1stRdEn : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				r1stRdEn	<= '0';
			else
				-- Request already accepted
				-- Optimize logic - not verifying state machine
				if ( rMtAwValid='1' and MtAwReady='1' ) then
					r1stRdEn	<= '1';
				else
					r1stRdEn	<= '0';
				end if;
			end if;
		end if;
	End Process u_r1stRdEn;

	-- Asserted to send data to DDR
	-- Burst transfer: Remain asserted at 1b until completely sending the last data
	u_rMtWValid : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtWValid	<= '0';
			else
				-- Clear after the last beat is accepted
				if ( rMtWLast='1' and MtWReady='1' ) then
					rMtWValid	<= '0';
				-- Asserted when the 1st data becomes valid
				elsif ( r1stRdEn='1' ) then
					rMtWValid	<= '1';
				else
					rMtWValid	<= rMtWValid;
				end if;
			end if;
		end if;
	End Process u_rMtWValid;

	-- Burst counter, 16 beats
	u_rWrBurstCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			-- Load value before start transferring
			if ( rMtState=stIdle ) then
				rWrBurstCnt(3 downto 0)	<= (others=>'1');
			else
				-- Current data is accepted
				if ( rMtWValid='1' and MtWReady='1' ) then
					rWrBurstCnt(3 downto 0)	<= rWrBurstCnt(3 downto 0) - 1;
				else
					rWrBurstCnt(3 downto 0)	<= rWrBurstCnt(3 downto 0);
				end if;
			end if;
		end if;
	End Process u_rWrBurstCnt;

	-- WLAST: high during the last beat of the burst
	u_rMtWLast : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtWLast	<= '0';
			else
				-- Last data beat is complete
				if ( rMtWLast='1' and MtWReady='1' ) then
					rMtWLast	<= '0';
				-- Last data in burst
				elsif ( rWrBurstCnt(3 downto 0)=1 and MtWReady='1' ) then
					rMtWLast	<= '1';
				else
					rMtWLast	<= rMtWLast;
				end if;
			end if;
		end if;
	End Process u_rMtWLast;

End Architecture rtl;
