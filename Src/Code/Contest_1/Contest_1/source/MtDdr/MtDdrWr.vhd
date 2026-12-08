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
-- Filename     MtDdrWr.vhd
-- Title        AXI4-Master DDR Write Controller
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         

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
		
		-- Command UserWrDdr I/F
		MtDdrWrReq				: in	std_logic;
		MtDdrWrBusy				: out	std_logic;
		MtDdrWrAddr				: in	std_logic_vector( 28 downto 7 );
		
		-- T2UWrFf
		WrFfRdEn				: out	std_logic;
		WrFfRdData				: in	std_logic_vector( 63 downto 0 );
		WrFfRdCnt				: in	std_logic_vector( 15 downto 0 );
		
		-- Master AXI4 Write Address
		MtAwId					: out	std_logic_vector(  3 downto 0 );
		MtAwAddr				: out 	std_logic_vector( 28 downto 0 );
		MtAwLen					: out	std_logic_vector(  7 downto 0 );
		MtAwSize				: out	std_logic_vector(  2 downto 0 );
		MtAwBurst				: out	std_logic_vector(  1 downto 0 );
		MtAwLock				: out	std_logic_vector(  0 downto 0 );
		MtAwValid				: out	std_logic;
		MtAwReady				: in	std_logic;
		
		-- Master AXI4 Write Data
		MtWData					: out 	std_logic_vector( 63 downto 0 );
		MtWStrb					: out 	std_logic_vector(  7 downto 0 );
		MtWLast					: out	std_logic;
		MtWValid				: out	std_logic;
		MtWReady				: in	std_logic;
		
		-- Master AXI4 Write Response
		MtBId					: in 	std_logic_vector(  3 downto 0 );
		MtBResp					: in 	std_logic_vector(  1 downto 0 );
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
							-- Write
							stChkWrRdy		,
							stWrTrans						
						);
	signal	rMtState			: MtStateType;						-- Write State
	
	-- UserWrDdr I/F
	signal	rMtBusy				: std_logic;						-- MtDdrWr Busy
	
	-- Master AXI4 Write Address 
	signal	rMtAwAddr			: std_logic_vector( 28 downto 7 );	-- Address
	signal	rMtAwValid			: std_logic;						-- Write Address Valid
	
	-- Master AXI4 Write Data
	signal	rMtWValid			: std_logic;						-- Write Data Valid
	signal	rMtWLast			: std_logic;						-- End of write burst
	
	-- Write internal controller
	signal	r1stRdEn			: std_logic;						-- 1st pulse to read Fifo
	signal	r1stRdEnUp			: std_logic;						-- Let r1stRdEn high only once
	signal	rWrBurstCnt			: std_logic_vector( 4 downto 0 );	-- Burst Counter 16 transfer
	
	-- Reset logic
	signal  rCntRst             : std_logic_vector( 4 downto 0 );	-- Write flush reset counter

Begin

----------------------------------------------------------------------------------
-- Output Assignment
----------------------------------------------------------------------------------
	
	-- UserWrDdr I/F
	MtDdrWrBusy			<= rMtBusy;
	
	-- AXI4 Write Address I/F
	MtAwId				<= "0000";
	MtAwAddr			<= rMtAwAddr(28 downto 7) & "000" & x"0"; 	-- Always align 16x64 bit = 128 byte unit (1 burst size)
	MtAwLen				<= x"0F";									-- 15 + 1 = 16 transfer per burst
	MtAwSize			<= "011";									-- 2^3 = 8 bytes (64 bits) per transfer
	MtAwBurst			<= "01";									-- Incrementing burst
	MtAwLock			<= "0";										-- normal access
	MtAwValid			<= rMtAwValid;
	
	-- AXI4 Write Data I/F
	MtWData				<= WrFfRdData;
	MtWStrb				<= x"FF";									-- All 16 bytes enable
	MtWLast				<= rMtWLast;
	MtWValid			<= rMtWValid;
	
	-- AXI4 Write Response I/F
	MtBReady			<= '1';										-- Always receive response
	
	-- T2UWrFf I/F
	WrFfRdEn			<= '1' when (r1stRdEn='1' or 				-- Read Fifo 1 clock in advance
									(rMtState=stWrTrans and 		-- Read others after each wrote to DDR
									 rMtWLast='0' and 
									 MtWReady='1') ) else '0';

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
					-- Wait start pulse
					when stIdle		=>
						if ( MtDdrWrReq='1' ) then
							-- Write transfers
							rMtState	<= stChkWrRdy;
						else
							rMtState	<= stIdle;
						end if;

					------------------------------------------------------
					-- Write Transfer
					when stChkWrRdy	=>
						-- At least 1 burst size available in T2UWrFf and
						if ( (WrFfRdCnt(15 downto 4)/=0) and 
						-- Write Address is accepted
							( MtAwReady='1' or rMtAwValid='0') ) then
							rMtState	<= stWrTrans;
						else
							rMtState	<= stChkWrRdy;
						end if;
						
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
	
	-- MtDdrWr Busy
	u_rMtBusy : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtBusy	<= '0';
			else
				-- Deassert at the end of transfer
				if ( rMtState=stWrTrans and (rMtWLast='1' and MtWReady='1') ) then
					rMtBusy	<= '0';
				elsif ( MtDdrWrReq='1' ) then
					rMtBusy	<= '1';
				else
					rMtBusy	<= rMtBusy;
				end if;
			end if;
		end if;
	End Process u_rMtBusy;

	------------------------------------------------------------------------------
	-- Write Address
	
	-- Write Address latch
	u_rMtAwAddr : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			-- Load command MtAddr buffer address
			if ( MtDdrWrReq='1' and rMtBusy='0' ) then
				rMtAwAddr(28 downto 7)	<= MtDdrWrAddr(28 downto 7);
			else
				rMtAwAddr(28 downto 7)	<= rMtAwAddr(28 downto 7);
			end if;
		end if;
	End Process u_rMtAwAddr;
	
	-- Write Address valid
	u_rMtAwValid : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rMtAwValid	<= '0';
			else
				if ( MtDdrWrReq='1' and rMtState=stIdle ) then
					rMtAwValid	<= '1';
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
	
	-- End of Transfer
	u_rMtWLast : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				-- flush write
			     if ( rCntRst=1 ) then
			         rMtWLast    <= '1';
			     else
			         rMtWLast    <= '0';
			     end if;
			else
			    -- Clear value before start transferring
                if ( rMtState=stIdle ) then
                    rMtWLast	<= '0';
                -- Last data in burst
                elsif ( rWrBurstCnt=1 and MtWReady='1' ) then
                    rMtWLast	<= '1';				
                else
                    rMtWLast	<= rMtWLast;
                end if;
            end if;
		end if;
	End Process u_rMtWLast;
	
	-- Data Write Valid
	u_rMtWValid : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				-- flush write
			    if ( rCntRst=0 ) then
			        rMtWValid   <= '0';
				else
				    rMtWValid   <= '1';
				end if;
			else
				-- Transfer data 
				if ( rMtWLast='1' and MtWReady='1' ) then
					rMtWValid	<= '0';
				-- State transfer
				elsif ( rMtState=stWrTrans or 
				-- or ( at the transition to state transfer
					  ( ( rMtState=stChkWrRdy and (WrFfRdCnt(15 downto 4)/=0) and ( MtAwReady='1' or rMtAwValid='0') ) and 
				--  	and T2UWrFf data was pre-read )
					  ( r1stRdEn='1' or r1stRdEnUp='1' ) ) ) then
					rMtWValid	<= '1';
				else
					rMtWValid	<= rMtWValid;
				end if;
			end if;
		end if;
	End Process u_rMtWValid;
	
	------------------------------------------------------------------------------
	-- Write

	-- 1st data pre-read for data ready at same time start transfer state
	u_r1stRdEn : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				r1stRdEn	<= '0';
			else
				-- When amount of data is sufficient
				if ( (WrFfRdCnt(15 downto 4)/=0) and r1stRdEn='0' and 
				-- And ( at stChkWrRdy or at the transition to stChkWrRdy )
				   ( (rMtState=stIdle and MtDdrWrReq='1') or rMtState=stChkWrRdy) ) then
					if ( r1stRdEnUp='1' ) then
						r1stRdEn	<= '0';
					else
						r1stRdEn	<= '1';
					end if;
				else
					r1stRdEn	<= '0';
				end if;
			end if;
		end if;
	End Process u_r1stRdEn;
	
	-- Let r1stRdEn become 1 once per transfer
	u_r1stRdEnUp : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				r1stRdEnUp	<= '0';
			else
				-- If r1stRdEn become 1
				if ( r1stRdEn='1' ) then
					r1stRdEnUp	<= '1';
				-- Reset at end of transfer
				elsif ( rMtWLast='1' and MtWReady='1' ) then
					r1stRdEnUp	<= '0';
				else
					r1stRdEnUp	<= r1stRdEnUp;
				end if;
			end if;
		end if;
	End Process u_r1stRdEnUp;
	
	-- Burst count 16 transfer
	u_rWrBurstCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
                -- Load value before start transferring
				-- At the same time as r1stRdEn
                if ( ( (WrFfRdCnt(15 downto 4)/=0) and r1stRdEn='0' and ( (rMtState=stIdle and MtDdrWrReq='1') or rMtState=stChkWrRdy) ) and r1stRdEnUp='0' ) then
                -- fixed Burst size 64 x 16 bit
                    rWrBurstCnt	<= "10000";
                -- End of burst transfer
                elsif ( (rMtWValid='1' and MtWReady='1') or r1stRdEn='1' ) then
                    rWrBurstCnt	<= rWrBurstCnt - 1;
                else
                    rWrBurstCnt	<= rWrBurstCnt;
                end if;
		end if;
	End Process u_rWrBurstCnt;
	
	------------------------------------------------------------------------------
	-- Reset logic (flush write)
	
	-- 16 transfer data write flush counter
	u_rCntRst : Process (Clk) is
	begin
	   if ( rising_edge(Clk) ) then
	       if ( RstB='0' ) then
	           if ( rCntRst=0 ) then
					rCntRst <= rCntRst;
	           else
					-- Count down
					rCntRst <= rCntRst - 1;
	           end if;
	       else
	           rCntRst <= "10000";
	       end if;
	   end if;
	End Process u_rCntRst;
	
End Architecture rtl;
