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
-- Filename     Contest1.vhd
-- Title        Top Module 
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      1.00
-- Author       C.Parinthorn
-- Date         2026/07/31
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity Contest1 Is
	Port 
	( 
		-- User Interface
		LED					: out 	std_logic_vector(  3 downto 0 );	-- HDMI Status
		Button				: in 	std_logic;							-- PL Key 2 (active low)
		rst_button			: in 	std_logic;							-- PL Key 1 (active low)
		SysClk	            : in	std_logic;							-- PL clock 50 MHz
		
		-- PS
		DDR_addr 			: inout std_logic_vector( 14 downto 0 );
		DDR_ba 				: inout std_logic_vector(  2 downto 0 );
		DDR_cas_n 			: inout std_logic;
		DDR_ck_n 			: inout std_logic;
		DDR_ck_p 			: inout std_logic;
		DDR_cke 			: inout std_logic;
		DDR_cs_n 			: inout std_logic;
		DDR_dm 				: inout std_logic_vector(  3 downto 0 );
		DDR_dq 				: inout std_logic_vector( 31 downto 0 );
		DDR_dqs_n 			: inout std_logic_vector(  3 downto 0 );
		DDR_dqs_p 			: inout std_logic_vector(  3 downto 0 );
		DDR_odt 			: inout std_logic;
		DDR_ras_n 			: inout std_logic;
		DDR_reset_n 		: inout std_logic;
		DDR_we_n 			: inout std_logic;
		
		FIXED_IO_ddr_vrn 	: inout std_logic;
		FIXED_IO_ddr_vrp 	: inout std_logic;
		FIXED_IO_mio 		: inout std_logic_vector( 53 downto 0 );
		FIXED_IO_ps_clk 	: inout std_logic;
		FIXED_IO_ps_porb 	: inout std_logic;
		FIXED_IO_ps_srstb 	: inout std_logic;	
		
		-- HDMI I/F
        hdmi_oen    		: out   std_logic;							-- HDMI power output control
        TMDS_clk_n  		: out   std_logic;							-- HDMI Serial clock Negative
        TMDS_clk_p  		: out   std_logic;							-- HDMI Serial clock Positive
        TMDS_data_n 		: out   std_logic_vector(  2 downto 0 );	-- HDMI Data Negative {blue, green ,red}
        TMDS_data_p 		: out   std_logic_vector(  2 downto 0 )		-- HDMI Data Positive {blue, green ,red}
	);
End Entity Contest1;

Architecture rtl of Contest1 Is

----------------------------------------------------------------------------------
-- Component declaration
----------------------------------------------------------------------------------

	Component MtDdr Is
	Port
	( 
		RstB   			    	: in	std_logic;							-- PL Key 1 (active low)
		Clk			        	: out 	std_logic;							-- PS clock 150 MHz
		
		-- PS
		DDR_addr 				: inout std_logic_vector( 14 downto 0 );
		DDR_ba 					: inout std_logic_vector(  2 downto 0 );
		DDR_cas_n 				: inout std_logic;
		DDR_ck_n 				: inout std_logic;
		DDR_ck_p 				: inout std_logic;
		DDR_cke 				: inout std_logic;
		DDR_cs_n 				: inout std_logic;
		DDR_dm 					: inout std_logic_vector(  3 downto 0 );
		DDR_dq 					: inout std_logic_vector( 31 downto 0 );
		DDR_dqs_n 				: inout std_logic_vector(  3 downto 0 );
		DDR_dqs_p 				: inout std_logic_vector(  3 downto 0 );
		DDR_odt 				: inout std_logic;
		DDR_ras_n 				: inout std_logic;
		DDR_reset_n 			: inout std_logic;
		DDR_we_n 				: inout std_logic;
		
		FIXED_IO_ddr_vrn 		: inout std_logic;
		FIXED_IO_ddr_vrp 		: inout std_logic;
		FIXED_IO_mio 			: inout std_logic_vector( 53 downto 0 );
		FIXED_IO_ps_clk 		: inout std_logic;
		FIXED_IO_ps_porb 		: inout std_logic;
		FIXED_IO_ps_srstb 		: inout std_logic;
		
		-- Memory Init
		MemInitDone				: out 	std_logic;
		
		-- MtDdrWr
		MtDdrWrReq				: in 	std_logic;
		MtDdrWrBusy				: out 	std_logic;
		MtDdrWrAddr				: in 	std_logic_vector( 28 downto 7 );
		
		-- T2UWrFf
		WrFfRdEn				: out 	std_logic;
		WrFfRdData				: in 	std_logic_vector( 63 downto 0 );
		WrFfRdCnt				: in 	std_logic_vector( 15 downto 0 );
		
		-- MtDdrRd
		MtDdrRdReq				: in 	std_logic;
		MtDdrRdBusy				: out 	std_logic;
		MtDdrRdAddr				: in 	std_logic_vector( 28 downto 7 );
		
		-- UWr2DFf
		RdFfWrEn				: out 	std_logic;
		RdFfWrData				: out 	std_logic_vector( 63 downto 0 );
		RdFfWrCnt				: in 	std_logic_vector( 15 downto 0 )
	);
	End Component MtDdr;
	
	Component HDMI Is
    Port 
	(  
        sys_clk     		: in    std_logic;							-- clock input 50 MHz
        video_clk   		: out   std_logic;							-- 65 MHz clock for 1024x768 
		rst_n				: in 	std_logic;							-- PL Key 1 (active low)
		
		-- HDMI Init
		HDMIReq				: in 	std_logic;							-- HDMI Begin Request
		HDMIBusy			: out 	std_logic;							-- HDMI Busy
		
        -- HDMI I/F
        hdmi_oen    		: out   std_logic;							-- HDMI power output control
        TMDS_clk_n  		: out   std_logic;							-- HDMI Serial clock Negative
        TMDS_clk_p  		: out   std_logic;							-- HDMI Serial clock Positive
        TMDS_data_n 		: out   std_logic_vector(  2 downto 0 );	-- HDMI Data Negative {blue, green ,red}
        TMDS_data_p 		: out   std_logic_vector(  2 downto 0 );	-- HDMI Data Positive {blue, green ,red}
		
		-- UWr2DFf
		RdFfRdEn			: out 	std_logic;
		RdFfEmpty			: in 	std_logic;
		RdFfRdData			: in 	std_logic_vector( 31 downto 0 );
		
		-- Video Clock Locked
		VidClkLocked   		: out   std_logic
    );
	End Component HDMI;
	
	Component TestPatt Is
	Port
	(
		RstB   			    : in	std_logic;						-- PL Key 1 (active low)
		Clk			        : in 	std_logic;						-- PS clock 150 MHz
		
		-- DipSwitch
		Start				: in	std_logic;							-- Button PL Key 2 (active low)
		DipSwitch			: in 	std_logic_vector(  1 downto 0 );	-- VIO
		
		-- HDMI Data Interface
		HDMIFfWrEn			: out	std_logic;
		HDMIFfWrData		: out	std_logic_vector( 23 downto 0 );
		HDMIFfWrCnt			: in	std_logic_vector( 15 downto 0 )
	);
	End Component TestPatt;
	
	Component UserWrDdr Is
	Port
	(
		RstB				: in	std_logic;							-- PL Key 1 (active low)
		Clk					: in	std_logic;							-- PS clock input 150 MHz

		-- WrCtrl I/F
		MemInitDone			: in	std_logic;
		MtDdrWrReq			: out	std_logic;
		MtDdrWrBusy			: in	std_logic;
		MtDdrWrAddr			: out	std_logic_vector( 28 downto 7 );
		
		-- T2UWrFf I/F
		T2UWrFfRdEn			: out	std_logic;
		T2UWrFfRdData		: in	std_logic_vector( 63 downto 0 );
		T2UWrFfRdCnt		: in	std_logic_vector( 15 downto 0 );
		
		-- UWr2DFf I/F
		UWr2DFfRdEn			: in	std_logic;
		UWr2DFfRdData		: out	std_logic_vector( 63 downto 0 );
		UWr2DFfRdCnt		: out	std_logic_vector( 15 downto 0 )
	);
	End Component UserWrDdr;
	
	Component UserRdDdr Is
	Port
	(
		RstB				: in	std_logic;							-- PL Key 1 (active low)
		Clk					: in	std_logic;							-- PS clock input 150 MHz

		DipSwitch			: in 	std_logic_vector(  1 downto 0 );	-- VIO
		
		-- HDMICtrl I/F
		HDMIReq				: out	std_logic;
		HDMIBusy			: in	std_logic;
		
		-- RdCtrl I/F
		MemInitDone			: in	std_logic;
		MtDdrRdReq			: out	std_logic;
		MtDdrRdBusy			: in	std_logic;
		MtDdrRdAddr			: out	std_logic_vector( 28 downto 7 );
		
		-- D2URdFf I/F
		D2URdFfWrEn			: in	std_logic;
		D2URdFfWrData		: in	std_logic_vector( 63 downto 0 );
		D2URdFfWrCnt		: out	std_logic_vector( 15 downto 0 );
		
		-- URd2HFf I/F
		URd2HFfWrEn			: out	std_logic;
		URd2HFfWrData		: out	std_logic_vector( 63 downto 0 );
		URd2HFfWrCnt		: in	std_logic_vector( 15 downto 0 )
	);
	End Component UserRdDdr;
	
	-- T2UWrFf
	Component fifo256x32to64 Is
	Port 
	(
		clk 				: in 	std_logic;							-- PS clock 150 MHZ
		rst 				: in 	std_logic;							-- Active high reset
		
		wr_en 				: in 	std_logic;
		din 				: in 	std_logic_vector( 31 downto 0 );
		wr_data_count 		: out 	std_logic_vector(  8 downto 0 );
		
		rd_en 				: in 	std_logic;
		dout 				: out	std_logic_vector( 63 downto 0 );
		rd_data_count 		: out 	std_logic_vector(  7 downto 0 );

		full 				: out 	std_logic;	
		empty 				: out 	std_logic;
		wr_rst_busy			: out 	std_logic;
		rd_rst_busy 		: out 	std_logic
	);
	End Component fifo256x32to64;
	
	-- UWr2DFf
	Component fifo128x64to32 Is
	PORT
	(
		wr_clk 				: in 	std_logic;							-- PS clock 150 MHz
		rd_clk         		: in 	std_logic;							-- video clock 65 MHz
		rst 				: in 	std_logic;							-- Active high reset
		
		din 				: in 	std_logic_vector( 63 downto 0 );
		wr_en 				: in 	std_logic;
		rd_en 				: in 	std_logic;
		dout	 			: out 	std_logic_vector( 31 downto 0 );
		full 				: out 	std_logic;
		empty 				: out 	std_logic;
		wr_data_count 		: out 	std_logic_vector(  6 downto 0 );
		wr_rst_busy 		: out 	std_logic;
		rd_rst_busy 		: out 	std_logic
	);
	End Component fifo128x64to32;
	
	-- Virtual input - as Dipswitch
	Component vio_0 Is
	Port 
	(
		clk					: in	std_logic;
		probe_out0			: out 	std_logic_vector(  1 downto 0 )		-- Dipswitch
	);
	End Component vio_0;
	
----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	-- Clk 
	signal 	Clk 			: std_logic;							-- PS clock 150 MHz
	signal  VidClk       	: std_logic;							-- video clock 65 MHz
	
	-- Reset debounce
	signal  rRstCnt         : std_logic_vector( 22 downto 0 );		-- Reset counter for debouncing
	signal	RstB			: std_logic;							-- Debounced reset button (active low)
	signal  rst             : std_logic;							-- active high reset
	
	-- Debounce
	signal	rButtonCnt		: std_logic_vector( 22 downto 0 );		-- Button counter for debouncing
	signal	rButtonCnt22	: std_logic_vector(  1 downto 0 );		-- DFF of rButtonCnt(22)
	signal	rButtonPulse	: std_logic;							-- Button pulse
	
	-- UWr2MtDdrWr I/F
	signal 	MtDdrWrReq		: std_logic;							-- DDR write request
	signal 	MtDdrWrBusy		: std_logic;							-- DDR write busy
	signal 	MtDdrWrAddr		: std_logic_vector( 28 downto 7 );		-- DDR write address
	signal 	UWr2DFfRdEn		: std_logic;							-- WrFf read enable
	signal 	UWr2DFfRdData	: std_logic_vector( 63 downto 0 );		-- WrFf read data
	signal 	UWr2DFfRdCnt	: std_logic_vector( 15 downto 0 );		-- WrFf read count
	
	-- T2UWrFf
	signal 	WrFfWrEn		: std_logic;							-- WrFf write enable 
	signal 	WrFfWrData		: std_logic_vector( 31 downto 0 );		-- WrFf write data, HDMIFfWrData padded with 0
	signal 	WrFfWrCnt		: std_logic_vector( 15 downto 0 );		-- WrFf write count padded with 1
	signal 	WrFfRdEn		: std_logic;							-- WrFf read enable
	signal 	WrFfRdData		: std_logic_vector( 63 downto 0 );		-- WrFf read data
	signal 	WrFfRdCnt		: std_logic_vector( 15 downto 0 );		-- WrFf read count padded with 0
	signal  WrFfWrDataCnt	: std_logic_vector(  8 downto 0 );		-- WrFf write count
	signal  WrFfRdDataCnt	: std_logic_vector(  7 downto 0 );		-- WrFf read count
	
	-- MtDdrRd2URd I/F
	signal 	MtDdrRdReq		: std_logic;							-- DDR read request
	signal 	MtDdrRdBusy		: std_logic;							-- DDR read busy
	signal 	MtDdrRdAddr		: std_logic_vector( 28 downto 7 );		-- DDR read address
	signal  D2URdFfWrEn		: std_logic;							-- RdFf write enable
	signal  D2URdFfWrData	: std_logic_vector( 63 downto 0 );		-- RdFf write data
	signal  D2URdFfWrCnt	: std_logic_vector( 15 downto 0 );		-- RdFf write count
	
	-- UWr2DFf
	signal 	RdFfWrEn		: std_logic;							-- RdFf write enable
	signal 	RdFfWrData		: std_logic_vector( 63 downto 0 );		-- RdFf write data
	signal 	RdFfWrCnt		: std_logic_vector( 15 downto 0 );		-- RdFf write count padded with 1
	signal 	RdFfRdEn		: std_logic;							-- RdFf read enable
	signal 	RdFfRdData		: std_logic_vector( 31 downto 0 );		-- RdFf read data
	signal 	RdFfEmpty		: std_logic;							-- RdFf empty
	signal 	RdFfWrDataCnt	: std_logic_vector(  6 downto 0 );		-- RdFf write count
	signal  RdFfRst         : std_logic;							-- RdFf active high reset
	
	-- TestPatt data
	signal  HDMIFfWrData    : std_logic_vector( 23 downto 0 );		-- RGB data write to WrFf
	
	-- VIO as Dipswitch
	signal  DipSwitch		: std_logic_vector(  1 downto 0 );		
	
	-- HDMI
	signal  VidClkLocked       : std_logic;							-- Video clock locked
	signal  rHDMIEn	        : std_logic;							-- HDMI control
	
	-- Memory Init
	signal 	MemInitDone		: std_logic;							-- Memory initialization
	
	-- HDMI Init
	signal 	HDMIReq			: std_logic;							-- Request HDMI start after MemInitDone
	signal 	HDMIBusy		: std_logic;							-- HDMI busy
	
begin

----------------------------------------------------------------------------------
-- Internal assignment
----------------------------------------------------------------------------------

    RdFfRst  					<= not VidClkLocked;				-- Release the reset when clock is locked
    
    rst       					<= not RstB;
	
	-- Padding
	WrFfWrData(31 downto 0)		<= x"00" & HDMIFfWrData(23 downto 0);
	
	WrFfWrCnt(15 downto 0)		<= x"F" & "111" & WrFfWrDataCnt(8 downto 0);
	WrFfRdCnt(15 downto 0)		<= x"00" & WrFfRdDataCnt(7 downto 0);
	
	RdFfWrCnt(15 downto 0)		<= x"FF" & '1' & RdFfWrDataCnt(6 downto 0);
    
----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------
	
	-- HDMI Control
	hdmi_oen					<= rHDMIEn;
	
	-- LED
	LED(0)						<= not rHDMIEn;		-- active low
	LED(3 downto 1)				<= (others=>'1');	-- not used

----------------------------------------------------------------------------------
-- DFF 
----------------------------------------------------------------------------------

	-----------------------------------------------------
	-- Reset Debounce
	
	-- Counter for reset debouncing
	u_rRstCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( rst_button='0' ) then
				rRstCnt	<= (others=>'0');
			else
				if ( rRstCnt(22)='1' ) then
					rRstCnt	<= rRstCnt;
				else
					rRstCnt	<= rRstCnt + 1;
				end if;
			end if;
		end if;
	End Process u_rRstCnt;

	-- Reset debounce
	u_RstB : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			RstB	<= rRstCnt(22);
		end if;
	End Process u_RstB;

	-----------------------------------------------------
	-- Debounce Button
	
	-- Counter for button debouncing
	u_rButtonCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rButtonCnt	<= (others=>'0');
			else
				if ( Button='0' ) then
					if ( rButtonCnt(22)='1' ) then
						rButtonCnt	<= rButtonCnt;
					else
						rButtonCnt	<= rButtonCnt + 1;
					end if;
				else
					rButtonCnt	<= (others=>'0');
				end if;
			end if;
		end if;
	End Process u_rButtonCnt;

	-- DFFs of rButtonCnt(22)
	u_rButtonCnt22 : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rButtonCnt22	<= "00";
			else
				rButtonCnt22	<= rButtonCnt22(0) & rButtonCnt(22);
			end if;
		end if;
	End Process u_rButtonCnt22;

	-- Button pulse
	u_rButtonPulse : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rButtonPulse	<= '0';
			else
				if ( rButtonCnt22(1 downto 0)="01" ) then
					rButtonPulse	<= '1';
				else
					rButtonPulse	<= '0';
				end if;
			end if;
		end if;
	End Process u_rButtonPulse;

	-----------------------------------------------------
	-- Component Mapping
    
	-- Master DDR 
	u_MtDdr : MtDdr
	Port Map
	( 
		RstB   			    => RstB					,
		Clk			        => Clk					,
		
		DDR_addr 			=> DDR_addr				,
		DDR_ba 				=> DDR_ba				,
		DDR_cas_n 			=> DDR_cas_n			,
		DDR_ck_n 			=> DDR_ck_n				,
		DDR_ck_p 			=> DDR_ck_p				,
		DDR_cke 			=> DDR_cke				,
		DDR_cs_n 			=> DDR_cs_n				,
		DDR_dm 				=> DDR_dm				,
		DDR_dq 				=> DDR_dq				,
		DDR_dqs_n 			=> DDR_dqs_n			,
		DDR_dqs_p 			=> DDR_dqs_p			,
		DDR_odt 			=> DDR_odt				,
		DDR_ras_n 			=> DDR_ras_n			,
		DDR_reset_n 		=> DDR_reset_n			,
		DDR_we_n 			=> DDR_we_n				,
		
		FIXED_IO_ddr_vrn 	=> FIXED_IO_ddr_vrn		,	
		FIXED_IO_ddr_vrp 	=> FIXED_IO_ddr_vrp		,	
		FIXED_IO_mio 		=> FIXED_IO_mio			,
		FIXED_IO_ps_clk 	=> FIXED_IO_ps_clk		,	
		FIXED_IO_ps_porb 	=> FIXED_IO_ps_porb		,	
		FIXED_IO_ps_srstb 	=> FIXED_IO_ps_srstb	,		
		
		MemInitDone			=> MemInitDone			,
		
		MtDdrWrReq			=> MtDdrWrReq			,
		MtDdrWrBusy			=> MtDdrWrBusy			,
		MtDdrWrAddr			=> MtDdrWrAddr			,
		
		WrFfRdEn			=> UWr2DFfRdEn			,	
		WrFfRdData			=> UWr2DFfRdData		,
		WrFfRdCnt			=> UWr2DFfRdCnt			,
		
		MtDdrRdReq			=> MtDdrRdReq			,
		MtDdrRdBusy			=> MtDdrRdBusy			,
		MtDdrRdAddr			=> MtDdrRdAddr			,
		
		RdFfWrEn			=> D2URdFfWrEn			,
		RdFfWrData			=> D2URdFfWrData		,
		RdFfWrCnt			=> D2URdFfWrCnt			
	);
	
	-- HDMI top module
	u_HDMI : HDMI 
    Port Map 
	(  
        sys_clk   	  		=> SysClk				,
        video_clk     		=> VidClk   	        ,
		rst_n				=> RstB					,
		
		HDMIReq				=> HDMIReq				,
		HDMIBusy			=> HDMIBusy				,
		
        hdmi_oen    		=> rHDMIEn				,
        TMDS_clk_n  		=> TMDS_clk_n			,	
        TMDS_clk_p  		=> TMDS_clk_p			,
        TMDS_data_n 		=> TMDS_data_n			,
        TMDS_data_p 		=> TMDS_data_p			,
		
		RdFfRdEn			=> RdFfRdEn				,
		RdFfEmpty			=> RdFfEmpty			,
		RdFfRdData			=> RdFfRdData           ,
		
		VidClkLocked      	=> VidClkLocked
    );
	
	-- Test pattern generater
	u_TestPatt : TestPatt 
	Port Map
	(
		RstB				=> RstB                 ,
		Clk					=> Clk                  ,
		
		Start				=> rButtonPulse			,
		DipSwitch			=> DipSwitch			,
		
		HDMIFfWrEn			=> WrFfWrEn				,
		HDMIFfWrData		=> HDMIFfWrData			,
		HDMIFfWrCnt			=> WrFfWrCnt			
	);
	
	-- User Write DDR
	u_UserWrDdr : UserWrDdr 
	Port Map
	(
		RstB				=> RstB					,
		Clk					=> Clk					,

		MemInitDone			=> MemInitDone			,
		MtDdrWrReq			=> MtDdrWrReq			,
		MtDdrWrBusy			=> MtDdrWrBusy			,
		MtDdrWrAddr			=> MtDdrWrAddr			,
		
		T2UWrFfRdEn			=> WrFfRdEn				,
		T2UWrFfRdData		=> WrFfRdData			,
		T2UWrFfRdCnt		=> WrFfRdCnt			,
		
		UWr2DFfRdEn			=> UWr2DFfRdEn			,
		UWr2DFfRdData		=> UWr2DFfRdData		,
		UWr2DFfRdCnt		=> UWr2DFfRdCnt			
	);
	
	-- User Read DDR
	u_UserRdDdr : UserRdDdr 
	Port Map
	(
		RstB				=> RstB				    ,
		Clk					=> Clk					,

		DipSwitch			=> DipSwitch			,
	
		HDMIReq				=> HDMIReq				,
		HDMIBusy			=> HDMIBusy				,
		
		MemInitDone			=> MemInitDone			,
		MtDdrRdReq			=> MtDdrRdReq			,
		MtDdrRdBusy			=> MtDdrRdBusy			,
		MtDdrRdAddr			=> MtDdrRdAddr			,
		
		D2URdFfWrEn			=> D2URdFfWrEn			,
		D2URdFfWrData		=> D2URdFfWrData		,
		D2URdFfWrCnt		=> D2URdFfWrCnt			,
		
		URd2HFfWrEn			=> RdFfWrEn				,
		URd2HFfWrData		=> RdFfWrData			,
		URd2HFfWrCnt		=> RdFfWrCnt			
	);
	
	-- Fifo from TestPatt to UserWrDdr
	u_T2UWrFf : fifo256x32to64 
	Port Map 
	(
		clk 				=> Clk					,
		rst 				=> rst					,
		
		wr_en 				=> WrFfWrEn				,
		din 				=> WrFfWrData			,
		wr_data_count 		=> WrFfWrDataCnt		,
		
		rd_en 				=> WrFfRdEn				,
		dout 				=> WrFfRdData			,
		rd_data_count 		=> WrFfRdDataCnt		,
		
		full 				=> open					,
		empty 				=> open					,
		wr_rst_busy			=> open					,
		rd_rst_busy 		=> open
	);
	
	-- Fifo from UserRdDdr to HDMI
	u_UWr2DFf : fifo128x64to32 
	Port Map 
	(
		wr_clk 				=> Clk					,
		rd_clk          	=> VidClk        		,
		rst 				=> RdFfRst		    	,
		
		din 				=> RdFfWrData			,
		wr_en 				=> RdFfWrEn				,
		wr_data_count 		=> RdFfWrDataCnt		,
		
		rd_en 				=> RdFfRdEn				,
		dout	 			=> RdFfRdData			,
		
		full 				=> open					,
		empty 				=> RdFfEmpty			,
		wr_rst_busy 		=> open					,
		rd_rst_busy 		=> open 
	);
	
	-- Dipswitch from VIO
	u_vio_0 : vio_0 
	Port Map(
		clk					=> Clk					,
		probe_out0			=> DipSwitch	
	);
	
End Architecture rtl;
