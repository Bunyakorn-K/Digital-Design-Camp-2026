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
-- Filename     TestPatt.vhd
-- Title        Test Pattern Generator
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         Writes one 1024x768 frame per Start pulse. DipSwitch selects the pattern.

-- Version      2.01
-- Author       C.Parama
-- Date         2026/12/11
-- Remark       Clean code

-- Version      2.00
-- Author       J.Natthapat
-- Date         2018/12/1
-- Remark       Add DipSwitch to select pattern (Vertical Color Bar, Horizontal Color Bar, Red Screen, and Blue Screen)

-- Version      1.00
-- Author       B.Attapon
-- Date         2017/11/17
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity TestPatt Is
	Port
	(
		RstB			: in	std_logic;							-- Reset (active low)
		Clk				: in	std_logic;							-- UserClk

		-- Control
		Start			: in	std_logic;							-- 1-clock pulse: write one frame
		DipSwitch		: in	std_logic_vector( 1 downto 0 );		-- 00: vertical bars, 01: horizontal bars, 10: red, 11: blue

		-- Pattern data out (to UserWrDdr)
		HDMIFfWrCnt		: in	std_logic_vector( 15 downto 0 );	-- U2DWrFf write count, padded with 1
		HDMIFfWrEn		: out	std_logic;
		HDMIFfWrData	: out	std_logic_vector( 23 downto 0 )		-- {red, green, blue}
	);
End Entity TestPatt;

Architecture rtl Of TestPatt Is

----------------------------------------------------------------------------------
-- Constant Declaration
----------------------------------------------------------------------------------

	constant	H_TOTAL		: integer	:= 1024 - 1;
	constant	V_TOTAL		: integer	:= 768 - 1;

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	-- Counter to generate data
	signal	rHCnt			: std_logic_vector( 9 downto 0 );	-- Count pixel (hor-axis)
	signal	rVCnt			: std_logic_vector( 9 downto 0 );	-- Count line (ver-axis)

	signal	rCnt128			: std_logic_vector( 6 downto 0 );	-- Count 0-127
	signal	rPulse128		: std_logic;						-- Asserted to 1 every 128 clock cycles

	signal	rEnable			: std_logic;						-- Test Pattern Enable

	-- Vertical Color Bar
	signal	rVCBRed			: std_logic_vector( 7 downto 0 );	-- Red component of VCB
	signal	rVCBGreen		: std_logic_vector( 7 downto 0 );	-- Green component of VCB
	signal	rVCBBlue		: std_logic_vector( 7 downto 0 );	-- Blue component of VCB

	-- Horizontal Color Bar
	signal	rHCBRed			: std_logic_vector( 7 downto 0 );	-- Red component of HCB
	signal	rHCBGreen		: std_logic_vector( 7 downto 0 );	-- Green component of HCB
	signal	rHCBBlue		: std_logic_vector( 7 downto 0 );	-- Blue component of HCB

	-- Test pattern output
	signal	rHDMIFfWrEn		: std_logic_vector( 2 downto 0 );	-- Write data to FIFO
	signal	rHDMIRed		: std_logic_vector( 7 downto 0 );	-- Red output
	signal	rHDMIGreen		: std_logic_vector( 7 downto 0 );	-- Green output
	signal	rHDMIBlue		: std_logic_vector( 7 downto 0 );	-- Blue output

Begin

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------

	HDMIFfWrEn					<= rHDMIFfWrEn(2);
	HDMIFfWrData(7 downto 0)	<= rHDMIBlue(7 downto 0);
	HDMIFfWrData(15 downto 8)	<= rHDMIGreen(7 downto 0);
	HDMIFfWrData(23 downto 16)	<= rHDMIRed(7 downto 0);

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------

	-- Count pixel (horizontal axis)
	u_rHCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rHCnt(9 downto 0)	<= (others=>'0');
			else
				if ( rHDMIFfWrEn(0)='1' ) then
					-- Last Horizontal pixel
					if ( rHCnt(9 downto 0)=H_TOTAL ) then
						rHCnt(9 downto 0)	<= (others=>'0');
					else
						rHCnt(9 downto 0)	<= rHCnt(9 downto 0) + 1;
					end if;
				else
					rHCnt(9 downto 0)	<= rHCnt(9 downto 0);
				end if;
			end if;
		end if;
	End Process u_rHCnt;

	-- Count line (vertical axis)
	u_rVCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rVCnt(9 downto 0)	<= (others=>'0');
			else
				if ( rHDMIFfWrEn(0)='1' and
					 -- Last Horizontal pixel
					 rHCnt(9 downto 0)=H_TOTAL ) then
					 -- Last Vertical pixel
					if ( rVCnt(9 downto 0)=V_TOTAL ) then
						rVCnt(9 downto 0)	<= (others=>'0');
					else
						rVCnt(9 downto 0)	<= rVCnt(9 downto 0) + 1;
					end if;
				else
					rVCnt(9 downto 0)	<= rVCnt(9 downto 0);
				end if;
			end if;
		end if;
	End Process u_rVCnt;

	-- Count 0-127
	u_rCnt128 : Process(Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rCnt128(6 downto 0)	<= (others=>'0');
			else
				rCnt128(6 downto 0)	<= rCnt128(6 downto 0) + 1;
			end if;
		end if;
	End Process u_rCnt128;

	-- Generate pulse every 128 clock cycles - verify the system when input data speed is slow
	u_rPulse128 : Process(Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rPulse128	<= '0';
			else
				if ( rCnt128(6 downto 0)=127 ) then
					rPulse128	<= '1';
				else
					rPulse128	<= '0';
				end if;
			end if;
		end if;
	End Process u_rPulse128;

	-- Asserted to generate only one image after detecting Start pulse
	u_rEnable : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rEnable		<= '0';
			else
				-- Request to generate new image
				if ( Start='1' ) then
					rEnable		<= '1';
				-- Last data is generated
				elsif ( rHDMIFfWrEn(0)='1' and rVCnt(9 downto 0)=V_TOTAL and rHCnt(9 downto 0)=H_TOTAL ) then
					rEnable		<= '0';
				else
					rEnable		<= rEnable;
				end if;
			end if;
		end if;
	End Process u_rEnable;

	-- Generate new data
	u_rHDMIFfWrEn : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rHDMIFfWrEn(2 downto 0)		<= "000";
			else
				rHDMIFfWrEn(2 downto 1)	<= rHDMIFfWrEn(1 downto 0);
				-- One write every 128 clocks, paused while U2DWrFf has 248 or more of its 255 entries used
				if ( rEnable='1' and not(rHDMIFfWrEn(0)='1' and rVCnt(9 downto 0)=V_TOTAL and rHCnt(9 downto 0)=H_TOTAL) ) then
					if ( HDMIFfWrCnt(15 downto 3)/=('1'&x"FFF") and rPulse128='1' ) then
						rHDMIFfWrEn(0)	<= '1';
					else
						rHDMIFfWrEn(0)	<= '0';
					end if;
				else
					rHDMIFfWrEn(0)	<= '0';
				end if;
			end if;
		end if;
	End Process u_rHDMIFfWrEn;

	-- Vertical Color Bar
	u_rVCBData : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			case ( conv_integer(rHCnt) ) is
				-- White
				when 0		=>
					rVCBRed(7 downto 0)		<= x"FF";
					rVCBGreen(7 downto 0)	<= x"FF";
					rVCBBlue(7 downto 0)	<= x"FF";
				-- Yellow
				when 128		=>
					rVCBRed(7 downto 0)		<= x"FF";
					rVCBGreen(7 downto 0)	<= x"FF";
					rVCBBlue(7 downto 0)	<= x"00";
				-- Cyan
				when 256	=>
					rVCBRed(7 downto 0)		<= x"00";
					rVCBGreen(7 downto 0)	<= x"FF";
					rVCBBlue(7 downto 0)	<= x"FF";
				-- Green
				when 384	=>
					rVCBRed(7 downto 0)		<= x"00";
					rVCBGreen(7 downto 0)	<= x"FF";
					rVCBBlue(7 downto 0)	<= x"00";
				-- Magenta
				when 512	=>
					rVCBRed(7 downto 0)		<= x"FF";
					rVCBGreen(7 downto 0)	<= x"00";
					rVCBBlue(7 downto 0)	<= x"FF";
				-- Red
				when 640	=>
					rVCBRed(7 downto 0)		<= x"FF";
					rVCBGreen(7 downto 0)	<= x"00";
					rVCBBlue(7 downto 0)	<= x"00";
				-- Blue
				when 768	=>
					rVCBRed(7 downto 0)		<= x"00";
					rVCBGreen(7 downto 0)	<= x"00";
					rVCBBlue(7 downto 0)	<= x"FF";
				-- Black
				when 896	=>
					rVCBRed(7 downto 0)		<= x"00";
					rVCBGreen(7 downto 0)	<= x"00";
					rVCBBlue(7 downto 0)	<= x"00";
				when others	=>
					rVCBRed(7 downto 0)		<= rVCBRed(7 downto 0);
					rVCBGreen(7 downto 0)	<= rVCBGreen(7 downto 0);
					rVCBBlue(7 downto 0)	<= rVCBBlue(7 downto 0);
			end case;
		end if;
	End Process u_rVCBData;

	-- Horizontal Color Bar
	u_rHCBData : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			case ( conv_integer(rVCnt) ) is
				-- Black
				when 0		=>
					rHCBRed(7 downto 0)		<= x"00";
					rHCBGreen(7 downto 0)	<= x"00";
					rHCBBlue(7 downto 0)	<= x"00";
				-- Blue
				when 96		=>
					rHCBRed(7 downto 0)		<= x"00";
					rHCBGreen(7 downto 0)	<= x"00";
					rHCBBlue(7 downto 0)	<= x"FF";
				-- Red
				when 192	=>
					rHCBRed(7 downto 0)		<= x"FF";
					rHCBGreen(7 downto 0)	<= x"00";
					rHCBBlue(7 downto 0)	<= x"00";
				-- Magenta
				when 288	=>
					rHCBRed(7 downto 0)		<= x"FF";
					rHCBGreen(7 downto 0)	<= x"00";
					rHCBBlue(7 downto 0)	<= x"FF";
				-- Green
				when 384	=>
					rHCBRed(7 downto 0)		<= x"00";
					rHCBGreen(7 downto 0)	<= x"FF";
					rHCBBlue(7 downto 0)	<= x"00";
				-- Cyan
				when 480	=>
					rHCBRed(7 downto 0)		<= x"00";
					rHCBGreen(7 downto 0)	<= x"FF";
					rHCBBlue(7 downto 0)	<= x"FF";
				-- Yellow
				when 576	=>
					rHCBRed(7 downto 0)		<= x"FF";
					rHCBGreen(7 downto 0)	<= x"FF";
					rHCBBlue(7 downto 0)	<= x"00";
				-- White
				when 672	=>
					rHCBRed(7 downto 0)		<= x"FF";
					rHCBGreen(7 downto 0)	<= x"FF";
					rHCBBlue(7 downto 0)	<= x"FF";

				when others	=>
					rHCBRed(7 downto 0)		<= rHCBRed(7 downto 0);
					rHCBGreen(7 downto 0)	<= rHCBGreen(7 downto 0);
					rHCBBlue(7 downto 0)	<= rHCBBlue(7 downto 0);
			end case;
		end if;
	End Process u_rHCBData;

	-- Pattern selected by DipSwitch
	u_HDMIFfWrData : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rHDMIRed(7 downto 0)	<= x"FF";	-- 255
				rHDMIGreen(7 downto 0)	<= x"FF";	-- 255
				rHDMIBlue(7 downto 0)	<= x"FF";	-- 255
			else
				case ( DipSwitch(1 downto 0) ) is
					-- Vertical Color Bar
					when "00" 	=>
						rHDMIRed(7 downto 0)	<= rVCBRed(7 downto 0);
						rHDMIGreen(7 downto 0)	<= rVCBGreen(7 downto 0);
						rHDMIBlue(7 downto 0)	<= rVCBBlue(7 downto 0);

					-- Horizontal Color Bar
					when "01"	=>
						rHDMIRed(7 downto 0)	<= rHCBRed(7 downto 0);
						rHDMIGreen(7 downto 0)	<= rHCBGreen(7 downto 0);
						rHDMIBlue(7 downto 0)	<= rHCBBlue(7 downto 0);

					-- Red Screen
					when "10"	=>
						rHDMIRed(7 downto 0)	<= x"FF";	-- 255
						rHDMIGreen(7 downto 0)	<= x"00";	-- 0
						rHDMIBlue(7 downto 0)	<= x"00";	-- 0

					-- Blue Screen
					-- when "11"
					when others =>
						rHDMIRed(7 downto 0)	<= x"00";	-- 0
						rHDMIGreen(7 downto 0)	<= x"00";	-- 0
						rHDMIBlue(7 downto 0)	<= x"FF";	-- 255
				end case;
			end if;
		end if;
	End Process u_HDMIFfWrData;

End Architecture rtl;