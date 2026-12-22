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
-- Filename     DataConv.vhd
-- Title        Convert 32-bit to RGB
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         Generates 1024x768 timing (65 MHz pixel clock)

-- Version      1.01
-- Author       C.Parama
-- Date         2026/12/11
-- Remark       Clean code

-- Version      1.00
-- Author       C.Parinthorn
-- Date         2026/05/31
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.ALL;
use IEEE.std_logic_ARITH.all;
use IEEE.std_logic_UNSIGNED.all;

Entity DataConv Is
	Port
	(
		rst_n				: in	std_logic;							-- active low reset
		clk					: in	std_logic;							-- video clock 65 MHz

		-- URd2HFf read side
		RdFfRdEn			: out	std_logic;
		RdFfEmpty			: in	std_logic;
		RdFfRdData			: in	std_logic_vector( 31 downto 0 );

		-- HDMI
		hs					: out	std_logic;							-- Horizontal Sync
		vs					: out	std_logic;							-- Vertical Sync
		de					: out	std_logic;							-- Data Enable
		rgb_r				: out	std_logic_vector( 7 downto 0 );
		rgb_g				: out	std_logic_vector( 7 downto 0 );
		rgb_b				: out	std_logic_vector( 7 downto 0 )
	);
End Entity DataConv;

Architecture rtl of DataConv Is
----------------------------------------------------------------------------------
-- Constant declaration
----------------------------------------------------------------------------------

	-- 1024 x 768 resolution
	constant	CONST_rHAct		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(1024	, 16)	;	-- horizontal active time (pixels)
	constant	CONST_H_FP		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(24		, 16)	;	-- horizontal front porch (pixels)
	constant	CONST_H_SYNC	: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(136	, 16)	;	-- horizontal sync time(pixels)
	constant	CONST_H_BP		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(160	, 16)	;	-- horizontal back porch (pixels)
	constant	CONST_V_ACTIVE	: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(768	, 16)	;	-- vertical active Time (lines)
	constant	CONST_V_FP		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(3		, 16)	;	-- vertical front porch (lines)
	constant	CONST_V_SYNC	: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(6		, 16)	;	-- vertical sync time (lines)
	constant	CONST_V_BP		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(29		, 16)	;	-- vertical back porch (lines)
	constant	CONST_HS_POL	: std_logic							:= conv_std_logic_vector(0		,  1)(0);	-- horizontal sync polarity, 1 : POSITIVE,0 : NEGATIVE;
	constant	CONST_VS_POL	: std_logic							:= conv_std_logic_vector(0		,  1)(0);	-- vertical sync polarity, 1 : POSITIVE,0 : NEGATIVE;

	constant	CONST_H_TOTAL	: std_logic_vector( 15 downto 0 )	:= CONST_rHAct + CONST_H_FP + CONST_H_SYNC + CONST_H_BP;	-- horizontal total time (pixels)
	constant	CONST_V_TOTAL	: std_logic_vector( 15 downto 0 )	:= CONST_V_ACTIVE + CONST_V_FP + CONST_V_SYNC + CONST_V_BP;	-- vertical total time (lines)

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	-- HDMI
	signal	rHSync			: std_logic_vector( 1 downto 0 );	-- horizontal sync register
	signal	rVSync			: std_logic_vector( 1 downto 0 );	-- vertical sync register
	signal	rHCnt			: std_logic_vector( 11 downto 0 );	-- horizontal counter
	signal	rVCnt			: std_logic_vector( 11 downto 0 );	-- vertical counter
	signal	rHAct			: std_logic;						-- horizontal video active
	signal	rVAct			: std_logic;						-- vertical video active
	signal	wRdFfRdEn		: std_logic;						-- read data from FIFO
	signal	rVdoEn			: std_logic;						-- video active(horizontal active and vertical active)

begin

----------------------------------------------------------------------------------
-- Internal assignment
----------------------------------------------------------------------------------

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------

	-- RGB
	hs						<= rHSync(1);
	vs						<= rVSync(1);
	de						<= rVdoEn;
	rgb_b					<= RdFfRdData( 	7 downto 0 );
	rgb_g					<= RdFfRdData( 15 downto 8 );
	rgb_r					<= RdFfRdData( 23 downto 16 );

	-- URd2HFf
	RdFfRdEn				<= wRdFfRdEn;

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------

	-- Read when FIFO has data during display time
	wRdFfRdEn	<= '1' when ( rHAct='1' and rVAct='1' and RdFfEmpty='0' ) else '0';

	-- Asserted to '1' when all data for display are valid
	-- RdFfRdData is valid one clock after wRdFfRdEn='1'
	u_rVdoEn : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				rVdoEn		<= '0';
			else
				rVdoEn		<= wRdFfRdEn;
			end if;
		end if;
	End Process u_rVdoEn;

-----------------------------------------------------
-- HSync

	-- Horizontal Counter
	u_rHCnt : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				rHCnt	<= (others=>'0');
			else
				if ( rHCnt=(CONST_H_TOTAL - 1) ) then  -- horizontal counter maximum value
					rHCnt	<= (others=>'0');
				else
					rHCnt	<= rHCnt + 1;
				end if;
			end if;
		end if;
	End Process u_rHCnt;

	-- Horizontal Sync Register
	u_rHSync : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				rHSync(1)	<= not CONST_HS_POL;	-- sync inactive
				rHSync(0)	<= not CONST_HS_POL;	-- sync inactive
			else
				rHSync(1)	<= rHSync(0);
				if ( rHCnt=(CONST_H_FP - 1) ) then  -- horizontal sync begin
					rHSync(0)	<= CONST_HS_POL;
				elsif ( rHCnt=(CONST_H_FP + CONST_H_SYNC - 1) ) then  -- horizontal sync end
					rHSync(0)	<= not CONST_HS_POL;
				else
					rHSync(0)	<= rHSync(0);
				end if;
			end if;
		end if;
	End Process u_rHSync;

	-- Horizontal Video Active
	u_rHAct : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				rHAct <= '0';
			else
				if ( rHCnt = (CONST_H_FP + CONST_H_SYNC + CONST_H_BP - 1) ) then  -- horizontal active begin
					rHAct <= '1';
				elsif ( rHCnt = (CONST_H_TOTAL- 1) ) then  -- horizontal active end
					rHAct <= '0';
				else
					rHAct <= rHAct;
				end if;
			end if;
		end if;
	End Process u_rHAct;

-----------------------------------------------------
-- VSync

	-- Vertical Counter
	u_rVCnt : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				rVCnt	<= (others=>'0');
			else
				if ( rHCnt=(CONST_H_FP - 1) ) then  -- once per line
					if ( rVCnt=(CONST_V_TOTAL - 1) ) then  -- vertical counter maximum value
						rVCnt	<= (others=>'0');
					else
						rVCnt	<= rVCnt + 1;
					end if;
				else
					rVCnt	<= rVCnt;
				end if;
			end if;
		end if;
	End Process u_rVCnt;

	-- Vertical Sync Register
	u_rVSync : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				rVSync(1)	<= not CONST_VS_POL;	-- sync inactive
				rVSync(0)	<= not CONST_VS_POL;	-- sync inactive
			else
				rVSync(1)	<= rVSync(0);
				if ( (rVCnt=CONST_V_FP - 1) and (rHCnt=CONST_H_FP - 1) ) then  -- vertical sync begin
					rVSync(0)	<= CONST_VS_POL;
				elsif ( (rVCnt=CONST_V_FP + CONST_V_SYNC - 1) and (rHCnt=CONST_H_FP - 1) ) then  -- vertical sync end
					rVSync(0)	<= not CONST_VS_POL;
				else
					rVSync(0)	<= rVSync(0);
				end if;
			end if;
		end if;
	End Process u_rVSync;

	-- Vertical Video Active
	u_rVAct : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				rVAct <= '0';
			else
				if ( (rVCnt = CONST_V_FP + CONST_V_SYNC + CONST_V_BP - 1) and (rHCnt = CONST_H_FP - 1) ) then  -- vertical active begin
					rVAct <= '1';
				elsif ( (rVCnt = CONST_V_TOTAL - 1) and (rHCnt = CONST_H_FP - 1) ) then  -- vertical active end
					rVAct <= '0';
				else
					rVAct <= rVAct;
				end if;
			end if;
		end if;
	End Process u_rVAct;


End Architecture rtl;
