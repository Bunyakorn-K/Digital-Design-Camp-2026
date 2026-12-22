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
-- Filename     HDMI.vhd
-- Title        HDMI Top Module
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
-- Author       C.Athit
-- Date         2026/08/05
-- Remark       Remove Component DataConv

-- Version      1.00
-- Author       C.Parinthorn
-- Date         2026/07/31
-- Remark       Update from ported file
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity HDMI Is
	Port
	(
		rst_n				: in	std_logic;							-- PL Key 1 (active low)
		sys_clk				: in	std_logic;							-- clock input 50 MHz
		video_clk			: out	std_logic;							-- 65 MHz clock for 1024x768

		HDMIEnable			: in	std_logic;							-- HDMI Enable (Enable this module)

		-- HDMI I/F
		hdmi_oen			: out	std_logic;							-- HDMI power output control
		TMDS_clk_n			: out	std_logic;							-- HDMI Serial clock Negative
		TMDS_clk_p			: out	std_logic;							-- HDMI Serial clock Positive
		TMDS_data_n			: out	std_logic_vector( 2 downto 0 );		-- HDMI Data Negative {blue, green ,red}
		TMDS_data_p			: out	std_logic_vector( 2 downto 0 );		-- HDMI Data Positive {blue, green ,red}

		-- UWr2DFf
		RdFfRdEn			: out	std_logic;
		RdFfEmpty			: in	std_logic;
		RdFfRdData			: in	std_logic_vector( 31 downto 0 );

		-- Video Clock Locked
		VidClkLocked		: out	std_logic
	);
End Entity HDMI;

Architecture rtl of HDMI Is

----------------------------------------------------------------------------------
-- Component declaration
----------------------------------------------------------------------------------

	-- Clock Wizard
	Component video_clock Is
	Port
	(
		reset				: in	std_logic;

		-- Clock in ports
		clk_in1				: in	std_logic;							-- PL clock in 50 MHz

		-- Clock out ports
		clk_out1			: out	std_logic;							-- video clock 65 MHz
		clk_out2			: out	std_logic;							-- serial clock 325 MHz

		-- Status and control signals
		locked				: out	std_logic							-- clock locked
	);
	End Component video_clock;

	Component cdc_sync Is
	Generic
	(
		STAGES		: integer := 2
	);
	Port
	(
		clk_out		: in	std_logic;
		async_in	: in	std_logic;
		sync_out	: out	std_logic
	);
	End Component cdc_sync;

	Component DataConv Is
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
	End Component DataConv;

	-- RGB to DVI
	Component rgb2dvi_0 Is
	Port
	(
		-- DVI 1.0 TMDS video interface
		TMDS_Clk_p			: out	std_logic;
		TMDS_Clk_n			: out	std_logic;
		TMDS_Data_p			: out	std_logic_vector( 2 downto 0 );
		TMDS_Data_n			: out	std_logic_vector( 2 downto 0 );
		oen					: out	std_logic;

		-- Auxiliary signals
		aRst_n				: in	std_logic;							-- asynchronous reset; must be reset when RefClk is not within spec

		-- Video in
		vid_pData			: in	std_logic_vector( 23 downto 0 );
		vid_pVDE			: in	std_logic;
		vid_pHSync			: in	std_logic;
		vid_pVSync			: in	std_logic;
		PixelClk			: in	std_logic;
		SerialClk			: in	std_logic							-- 5x PixelClk
	);
	End Component rgb2dvi_0;

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	-- reset signal for clock wizard
	signal	clk_rst			: std_logic;								-- active high reset

	-- clock locking
	signal	clk_locked		: std_logic;								-- video clock locked

	signal	HDMIEn_cdc		: std_logic;								-- HDMI Enable after cdc
	-- HDMI
	signal	video_clk_1x	: std_logic;								-- video clock 65 MHz for 1024x768
	signal	video_clk_5x	: std_logic;								-- serial clock 325 MHz = video clock x 5
	signal	video_hs		: std_logic;								-- Horizontal Sync
	signal	video_vs		: std_logic;								-- Vertical Sync
	signal	video_de		: std_logic;								-- Data Enable
	signal	vid_pData		: std_logic_vector( 23 downto 0 );			-- RGB Data

	-- URd2HDMI I/F
	signal	rHDMIReady		: std_logic;								-- HDMI Ready

Begin

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------

	video_clk		<= video_clk_1x;

	-- video clock locked
	VidClkLocked	<= clk_locked;

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------

	u_HDMIEn_cdc : cdc_sync Generic map (STAGES=>2)
	Port map ( clk_out=>video_clk_1x, async_in=>HDMIEnable, sync_out=>HDMIEn_cdc);

	-- Asserted to 1b when clock is stable and user is ready
	-- Use to start the display module
	u_rHDMIReady: Process (video_clk_1x) Is
	Begin
		if ( rising_edge(video_clk_1x) ) then
			rHDMIReady		<= HDMIEn_cdc and clk_locked;
		end if;
	End Process u_rHDMIReady;

	-----------------------------------------------------
	-- Component Mapping

	clk_rst		<= not rst_n;

	-- Clock gen to rgb2dvi
	u_video_clock_m0 : video_clock
	Port map
	(
		reset			=> clk_rst				,
		clk_in1			=> sys_clk				,

		clk_out1		=> video_clk_1x			,
		clk_out2		=> video_clk_5x			,
		locked			=> clk_locked
	);

	-- From UWr2DFf to rgb2dvi
	u_DataConv : DataConv
	Port map
	(
		rst_n			=> rHDMIReady			,
		clk				=> video_clk_1x			,

		-- Fifo
		RdFfRdEn		=> RdFfRdEn				,
		RdFfEmpty		=> RdFfEmpty			,
		RdFfRdData		=> RdFfRdData			,

		-- HDMI
		hs				=> video_hs				,
		vs				=> video_vs				,
		de				=> video_de				,
		rgb_r			=> vid_pData(23 downto 16),
		rgb_g			=> vid_pData(15 downto 8),
		rgb_b			=> vid_pData(7 downto 0)
	);

	-- HDMI Display interface
	u_rgb2dvi_m0 : rgb2dvi_0
	Port map
	(
		TMDS_Clk_p		=> TMDS_clk_p			,
		TMDS_Clk_n		=> TMDS_clk_n			,
		TMDS_Data_p		=> TMDS_data_p			,
		TMDS_Data_n		=> TMDS_data_n			,
		oen				=> hdmi_oen				,

		aRst_n			=> rHDMIReady			,

		vid_pData		=> vid_pData			,
		vid_pVDE		=> video_de				,
		vid_pHSync		=> video_hs				,
		vid_pVSync		=> video_vs				,
		PixelClk		=> video_clk_1x			,
		SerialClk		=> video_clk_5x
	);

End Architecture rtl;
