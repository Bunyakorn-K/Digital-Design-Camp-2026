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
-- Filename     MtDdrRd.vhd
-- Title        AXI4-Master DDR Read Controller
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      1.01
-- Author 		C.Parinthorn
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

Entity MtDdrRd Is
    Port 
	(	
		RstB					: in	std_logic;							-- Reset (Active low)
		Clk						: in	std_logic;							-- PS clock 150 MHz

		-- Command UserRdDdr I/F
		MtDdrRdReq				: in	std_logic;
		MtDdrRdBusy				: out	std_logic;
		MtDdrRdAddr				: in	std_logic_vector( 28 downto 7 );
		
		-- UWr2DFf
		RdFfWrEn				: out	std_logic;
		RdFfWrData				: out	std_logic_vector( 63 downto 0 );
		RdFfWrCnt				: in	std_logic_vector( 15 downto 0 );
		
		-- AXI4 Read Address
		MtArId					: out	std_logic_vector(  3 downto 0 );
		MtArAddr				: out	std_logic_vector( 28 downto 0 );
		MtArLen					: out	std_logic_vector(  7 downto 0 );
		MtArSize				: out 	std_logic_vector(  2 downto 0 );
		MtArBurst				: out 	std_logic_vector(  1 downto 0 );
		MtArLock				: out 	std_logic_vector(  0 downto 0 );
		MtArValid				: out 	std_logic;
		MtArReady				: in 	std_logic;
		
		-- AXI4 Read data
		MtRId					: in	std_logic_vector(  3 downto 0 );
		MtRData					: in 	std_logic_vector( 63 downto 0 );
		MtRResp					: in	std_logic_vector(  1 downto 0 );
		MtRLast					: in 	std_logic;
		MtRValid				: in 	std_logic;
		MtRReady				: out 	std_logic
	);							
End Entity MtDdrRd;

Architecture rtl Of MtDdrRd Is

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	type	MtStateType is
						(
							stIdle			,
							-- Read
							stChkRdRdy		,
							stRdTrans							
						);
	signal	rMtState			: MtStateType;						-- Read State
	
	-- UserRdDdr I/F
	signal	rMtBusy				: std_logic;						-- MtDdrRd Busy
	
	-- AXI4 Read Address I/F
	signal 	rMtArValid			: std_logic;						-- Read Address Valid
	signal	rMtArAddr			: std_logic_vector( 28 downto 7 );	-- Read Address
	
	-- AXI4 Read Data I/F
	signal 	rMtRReady			: std_logic;						-- Read Data Ready

Begin

----------------------------------------------------------------------------------
-- Output Assignment
----------------------------------------------------------------------------------
	
	-- UserRdDdr I/F
	MtDdrRdBusy			<= rMtBusy;
	
	-- AXI4 Read Address I/F
	MtArId				<= "0000";
	MtArAddr			<= rMtArAddr(28 downto 7) & "000" & x"0";	-- Always align 16x64 bit = 128 byte unit (1 burst size)
	MtArLen				<= x"0F";									-- 15 + 1 = 16 transfer per burst
	MtArSize			<= "011";									-- 2^3 = 8 bytes (64 bits) per transfer
	MtArBurst			<= "01";									-- Incrementing burst
	MtArLock			<= "0";										-- normal access
	MtArValid			<= rMtArValid;
	
	-- AXI4 Read Data I/F
	MtRReady			<= rMtRReady;
	
	-- UWr2DFf I/F
	RdFfWrData			<= MtRData;
	RdFfWrEn			<= '1' when (MtRValid='1' and				-- Write UWr2DFf as data is being read
									 rMtState=stRdTrans ) else '0';
	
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
					-- Wait start pulse
					when stIdle		=>
						if ( MtDdrRdReq='1' ) then
							-- Read transfers
							rMtState	<= stChkRdRdy;
						else
							rMtState	<= stIdle;
						end if;

					------------------------------------------------------
					-- Read Transfer
					when stChkRdRdy	=>
						-- At least 1 burst size is free in UWr2DFf and 
						if ( RdFfWrCnt(15 downto 5)/=("111"&x"FF") and 
						-- Read Address is accepted
							(rMtArValid='0' or MtArReady='1' ) ) then
							rMtState	<= stRdTrans;
						else
							rMtState	<= stChkRdRdy;
						end if;
					
					when stRdTrans	=>
						-- Last data in burst
						if ( MtRLast='1' and MtRValid='1' ) then
							-- End command
							rMtState	<= stIdle;
						else
							rMtState	<= stRdTrans;
						end if;
					
				end case;
			end if;
		end if;
	End Process u_rMtState;
	
	-- MtDdrRd Busy
	u_rMtBusy : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtBusy	<= '0';
			else
				-- Deassert at the end of transfer
				if ( rMtState=stIdle or (MtRLast='1' and MtRValid='1') ) then
					if ( MtDdrRdReq='1' and rMtBusy='0' ) then
						rMtBusy	<= '1';
					else
						rMtBusy	<= '0';
					end if;
				else
					rMtBusy	<= '1';
				end if;
			end if;
		end if;
	End Process u_rMtBusy;
	
	------------------------------------------------------------------------------
	-- Read Address
	
	-- Read Address
	u_rMtArAddr : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			-- Load command MtAddr buffer address
			if ( MtDdrRdReq='1' ) then
				rMtArAddr(28 downto 7)	<= MtDdrRdAddr(28 downto 7);
			else
				rMtArAddr(28 downto 7)	<= rMtArAddr(28 downto 7);
			end if;
		end if;
	End Process u_rMtArAddr;
	
	-- Read Address Valid
	u_rMtArValid : Process (Clk) IS
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtArValid	<= '0';
			else
				if ( rMtState=stIdle and MtDdrRdReq='1' ) then
					rMtArValid	<= '1';
				elsif ( MtArReady='1' ) then
					rMtArValid	<= '0';
				else
					rMtArValid	<= rMtArValid;
				end if;
			end if;
		end if;
	End Process u_rMtArValid;

	------------------------------------------------------------------------------
	-- Read Data
	
	-- Read Data Ready
	u_rMtRReady : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				-- flush read
				if ( MtRValid='1' ) then
				    rMtRReady    <= '1';
				else
				    rMtRReady    <= '0';
				end if;
			else
				-- Deassert at the end of transfer
				if ( MtRLast='1' and MtRValid='1' ) then
					rMtRReady		<= '0';
				-- Assert at the transition to stRdTrans
				elsif ( rMtState=stChkRdRdy and RdFfWrCnt(15 downto 5)/=("111"&x"FF") and (rMtArValid='0' or MtArReady='1' ) ) then
					rMtRReady		<= '1';
				else
					rMtRReady		<= rMtRReady;
				end if;
			end if;
		end if;
	End Process u_rMtRReady;
	
End Architecture rtl;
