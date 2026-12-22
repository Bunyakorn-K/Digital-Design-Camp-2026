----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
-- Filename     Contest1.vhd
-- Title        Top Module
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.
-- Syntax       VHDL
-- Note         Clock domains
--              - UserClk  (UserClkGen from SysClk)           : TestPatt, UserWrDdr, UserRdDdr,
--                                                               VIO, reset and button debounce
--              - Clk      (PS clock 150 MHz)                 : MtDdrWr, MtDdrRd (inside MtDdr)
--              - VidClk   (65 MHz, video_clock from SysClk)  : HDMI DataConv/rgb2dvi
--              - SysClkG  (50 MHz, SysClk after BUFG)       : HDMIReq/HDMIBusy logic in HDMI, debug hub
--              Data crosses domains through independent-clock FIFOs:
--              - u_U2DWrFf  : UserClk -> Clk     (32 -> 64 bit)
--              - u_D2URdFf  : Clk     -> UserClk (64 -> 32 bit)
--              - u_URd2HFf  : UserClk -> VidClk  (32 -> 32 bit)
--              Control signals cross domains inside MtDdr and HDMI (2-FF synchronizers).

-- Version      1.01
-- Author       C.Parama
-- Date         2026/12/11
-- Remark       Clean code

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

library UNISIM;
use UNISIM.vcomponents.all;

Entity Contest1 Is
	Port
	(
		-- User Interface
		LED					: out	std_logic_vector( 3 downto 0 );		-- Active low. LED(0): HDMI running, LED(3:1): not used
		Button				: in	std_logic;							-- PL Key 2 (active low)
		SysClk				: in	std_logic;							-- PL clock 50 MHz

		-- PS
		DDR_addr			: inout	std_logic_vector( 14 downto 0 );
		DDR_ba				: inout	std_logic_vector( 2 downto 0 );
		DDR_cas_n			: inout	std_logic;
		DDR_ck_n			: inout	std_logic;
		DDR_ck_p			: inout	std_logic;
		DDR_cke				: inout	std_logic;
		DDR_cs_n			: inout	std_logic;
		DDR_dm				: inout	std_logic_vector( 3 downto 0 );
		DDR_dq				: inout	std_logic_vector( 31 downto 0 );
		DDR_dqs_n			: inout	std_logic_vector( 3 downto 0 );
		DDR_dqs_p			: inout	std_logic_vector( 3 downto 0 );
		DDR_odt				: inout	std_logic;
		DDR_ras_n			: inout	std_logic;
		DDR_reset_n			: inout	std_logic;
		DDR_we_n			: inout	std_logic;

		FIXED_IO_ddr_vrn	: inout	std_logic;
		FIXED_IO_ddr_vrp	: inout	std_logic;
		FIXED_IO_mio		: inout	std_logic_vector( 53 downto 0 );
		FIXED_IO_ps_clk		: inout	std_logic;
		FIXED_IO_ps_porb	: inout	std_logic;
		FIXED_IO_ps_srstb	: inout	std_logic;

		-- HDMI I/F
		hdmi_oen			: out	std_logic;							-- HDMI power output control
		TMDS_clk_n			: out	std_logic;							-- HDMI Serial clock Negative
		TMDS_clk_p			: out	std_logic;							-- HDMI Serial clock Positive
		TMDS_data_n			: out	std_logic_vector( 2 downto 0 );		-- HDMI Data Negative (0)=blue (1)=green (2)=red
		TMDS_data_p			: out	std_logic_vector( 2 downto 0 )		-- HDMI Data Positive (0)=blue (1)=green (2)=red
	);
End Entity Contest1;

Architecture rtl of Contest1 Is

----------------------------------------------------------------------------------
-- Component declaration
----------------------------------------------------------------------------------

	-- User clock generator
	Component UserClkGen Is
	Port
	(
		clk_in1				: in	std_logic;							-- 50 MHz from BUFG
		clk_out1			: out	std_logic;							-- UserClk (frequency set in UserClkGen)
		reset				: in	std_logic;							-- active high
		locked				: out	std_logic
	);
	End Component UserClkGen;

	Component cdc_sync Is
	Generic
	(
		STAGES		: integer := 2	-- 2 or 3 stages is standard
	);
	Port
	(
		clk_out		: in	std_logic;
		async_in	: in	std_logic;
		sync_out	: out	std_logic
	);
	End Component cdc_sync;

	-- Virtual input - as Dipswitch
	Component vio_0 Is
	Port
	(
		clk					: in	std_logic;
		probe_out0			: out	std_logic_vector( 1 downto 0 )		-- Dipswitch
	);
	End Component vio_0;

	Component TestPatt Is
	Port
	(
		RstB				: in	std_logic;							-- Reset (active low)
		Clk					: in	std_logic;							-- UserClk

		-- Control
		Start				: in	std_logic;							-- 1-clock pulse from Button (PL Key 2)
		DipSwitch			: in	std_logic_vector( 1 downto 0 );		-- VIO

		-- Pattern data out (T2UWr I/F of UserWrDdr)
		HDMIFfWrEn			: out	std_logic;
		HDMIFfWrData		: out	std_logic_vector( 23 downto 0 );
		HDMIFfWrCnt			: in	std_logic_vector( 15 downto 0 )
	);
	End Component TestPatt;

	Component UserWrDdr Is
	Port
	(
		RstB			: in	std_logic;							-- Reset (active low), PL Key 1 debounced
		Clk				: in	std_logic;							-- UserClk (frequency set in UserClkGen)
		
		DipSwitch		: in	std_logic_vector( 1 downto 0 );

		-- DDR
		MemInitDone		: in	std_logic;

		-- Write Command FIFO - Write interface
		U2DCmdFfWrCnt	: in	std_logic_vector( 7 downto 0 );		-- write count, padded with 1
		U2DCmdFfWrEn	: out	std_logic;
		U2DCmdFfWrData	: out	std_logic_vector( 21 downto 0 );

		-- Write Data FIFO - Write interface
		U2DDataFfWrCnt	: in	std_logic_vector( 15 downto 0 );	-- write count, padded with 1
		U2DDataFfWrEn	: out	std_logic;
		U2DDataFfWrData	: out	std_logic_vector( 31 downto 0 );

		-- T2UWr I/F (FIFO write I/F from TestPatt)
		T2UWrEn			: in	std_logic;
		T2UWrData		: in	std_logic_vector( 31 downto 0 );
		T2UWrCnt		: out	std_logic_vector( 15 downto 0 )		-- U2DWrFf write count, padded with 1
	);
	End Component UserWrDdr;

	Component asynfifo32x22 Is
	Port
	(
		wr_clk				: in	std_logic;
		rd_clk				: in	std_logic;
		rst					: in	std_logic;

		wr_en				: in	std_logic;
		din					: in	std_logic_vector( 21 downto 0 );
		wr_data_count		: out	std_logic_vector( 4 downto 0 );

		rd_en				: in	std_logic;
		dout				: out	std_logic_vector( 21 downto 0 );
		rd_data_count		: out	std_logic_vector( 4 downto 0 );

		full				: out	std_logic;
		empty				: out	std_logic
	);
	End Component asynfifo32x22;

	-- U2DWrFf (UserClk -> Clk)
	Component fifo256x32to64 Is
	Port
	(
		wr_clk				: in	std_logic;							-- UserClk
		rd_clk				: in	std_logic;							-- PS clock 150 MHz
		rst					: in	std_logic;							-- Active high reset

		wr_en				: in	std_logic;
		din					: in	std_logic_vector( 31 downto 0 );
		wr_data_count		: out	std_logic_vector( 7 downto 0 );

		rd_en				: in	std_logic;
		dout				: out	std_logic_vector( 63 downto 0 );
		rd_data_count		: out	std_logic_vector( 6 downto 0 );

		full				: out	std_logic;
		empty				: out	std_logic;
		wr_rst_busy			: out	std_logic;
		rd_rst_busy			: out	std_logic
	);
	End Component fifo256x32to64;

	Component MtDdr Is
	Port
	(
		RstB					: in	std_logic;							-- Reset (active low), UserClk domain
		UserClk					: in	std_logic;							-- User clock

		-- PS
		MAxiRstB				: out	std_logic;							-- PS Master AXI Reset
		Clk						: out	std_logic;							-- PS clock 150 MHz

		DDR_addr				: inout	std_logic_vector( 14 downto 0 );
		DDR_ba					: inout	std_logic_vector( 2 downto 0 );
		DDR_cas_n				: inout	std_logic;
		DDR_ck_n				: inout	std_logic;
		DDR_ck_p				: inout	std_logic;
		DDR_cke					: inout	std_logic;
		DDR_cs_n				: inout	std_logic;
		DDR_dm					: inout	std_logic_vector( 3 downto 0 );
		DDR_dq					: inout	std_logic_vector( 31 downto 0 );
		DDR_dqs_n				: inout	std_logic_vector( 3 downto 0 );
		DDR_dqs_p				: inout	std_logic_vector( 3 downto 0 );
		DDR_odt					: inout	std_logic;
		DDR_ras_n				: inout	std_logic;
		DDR_reset_n				: inout	std_logic;
		DDR_we_n				: inout	std_logic;

		FIXED_IO_ddr_vrn		: inout	std_logic;
		FIXED_IO_ddr_vrp		: inout	std_logic;
		FIXED_IO_mio			: inout	std_logic_vector( 53 downto 0 );
		FIXED_IO_ps_clk			: inout	std_logic;
		FIXED_IO_ps_porb		: inout	std_logic;
		FIXED_IO_ps_srstb		: inout	std_logic;

		-- Memory Init (UserClk domain)
		MemInitDone				: out	std_logic;

		-- Write Command FIFO - Read interface
		U2DCmdFfEmpty			: in	std_logic;
		U2DCmdFfRdEn			: out	std_logic;
		U2DCmdFfRdData			: in	std_logic_vector( 21 downto 0 );

		-- Write Data FIFO - Read interface
		U2DDataFfRdEn			: out	std_logic;
		U2DDataFfRdData			: in	std_logic_vector( 63 downto 0 );
		U2DDataFfRdCnt			: in	std_logic_vector( 15 downto 0 );

		-- Read Command FIFO - Read interface
		D2UCmdFfEmpty			: in	std_logic;
		D2UCmdFfRdEn			: out	std_logic;
		D2UCmdFfRdData			: in	std_logic_vector( 21 downto 0 );

		-- Read Data FIFO - Write interface
		D2UDataFfWrEn			: out	std_logic;
		D2UDataFfWrData			: out	std_logic_vector( 63 downto 0 );
		D2UDataFfWrCnt			: in	std_logic_vector( 15 downto 0 )
	);
	End Component MtDdr;

	-- D2URdFf (Clk -> UserClk)
	Component fifo128x64to32 Is
	PORT
	(
		wr_clk				: in	std_logic;							-- PS clock 150 MHz
		rd_clk				: in	std_logic;							-- UserClk
		rst					: in	std_logic;							-- Active high reset

		din					: in	std_logic_vector( 63 downto 0 );
		wr_en				: in	std_logic;
		rd_en				: in	std_logic;
		dout				: out	std_logic_vector( 31 downto 0 );
		full				: out	std_logic;
		empty				: out	std_logic;
		wr_data_count		: out	std_logic_vector( 6 downto 0 );
		wr_rst_busy			: out	std_logic;
		rd_rst_busy			: out	std_logic
	);
	End Component fifo128x64to32;

	Component UserRdDdr Is
	Port
	(
		RstB			: in	std_logic;							-- Reset (active low), PL Key 1 debounced
		Clk				: in	std_logic;							-- UserClk (frequency set in UserClkGen)

		DipSwitch		: in	std_logic_vector( 1 downto 0 );		-- VIO, selects frame buffer to display

		-- HDMICtrl I/F
		HDMIEnable		: out	std_logic;

		-- DDR
		MemInitDone		: in	std_logic;

		-- Read Command FIFO - Write interface
		D2UCmdFfWrCnt	: in	std_logic_vector( 7 downto 0 );		-- write count, padded with 1
		D2UCmdFfWrEn	: out	std_logic;
		D2UCmdFfWrData	: out	std_logic_vector( 21 downto 0 );

		-- Read Data FIFO - Read interface
		D2UDataFfEmpty	: in	std_logic;
		D2UDataFfRdEn	: out	std_logic;
		D2UDataFfRdData	: in	std_logic_vector( 31 downto 0 );

		-- URd2HFf I/F (write side of async FIFO to HDMI)
		URd2HFfWrEn		: out	std_logic;
		URd2HFfWrData	: out	std_logic_vector( 31 downto 0 );
		URd2HFfWrCnt	: in	std_logic_vector( 15 downto 0 )		-- write count, padded with 1
	);
	End Component UserRdDdr;

	-- URd2HFf (UserClk -> VidClk)
	Component fifo512x32to32 Is
	PORT
	(
		wr_clk				: in	std_logic;							-- UserClk
		rd_clk				: in	std_logic;							-- video clock 65 MHz
		rst					: in	std_logic;							-- Active high reset

		din					: in	std_logic_vector( 31 downto 0 );
		wr_en				: in	std_logic;
		rd_en				: in	std_logic;
		dout				: out	std_logic_vector( 31 downto 0 );
		full				: out	std_logic;
		empty				: out	std_logic;
		wr_data_count		: out	std_logic_vector( 8 downto 0 );
		wr_rst_busy			: out	std_logic;
		rd_rst_busy			: out	std_logic
	);
	End Component fifo512x32to32;

	Component HDMI Is
	Port
	(
		rst_n				: in	std_logic;							-- Reset (active low), UserClk domain
		sys_clk				: in	std_logic;							-- clock input 50 MHz (from BUFG)
		video_clk			: out	std_logic;							-- 65 MHz clock for 1024x768

		HDMIEnable			: in	std_logic;							-- HDMI Begin Request

		-- HDMI I/F
		hdmi_oen			: out	std_logic;							-- HDMI power output control
		TMDS_clk_n			: out	std_logic;							-- HDMI Serial clock Negative
		TMDS_clk_p			: out	std_logic;							-- HDMI Serial clock Positive
		TMDS_data_n			: out	std_logic_vector( 2 downto 0 );		-- HDMI Data Negative
		TMDS_data_p			: out	std_logic_vector( 2 downto 0 );		-- HDMI Data Positive

		-- URd2HFf read side (video clock domain)
		RdFfRdEn			: out	std_logic;
		RdFfEmpty			: in	std_logic;
		RdFfRdData			: in	std_logic_vector( 31 downto 0 );

		-- Video Clock Locked
		VidClkLocked		: out	std_logic
	);
	End Component HDMI;

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	-- Clk
	signal	SysClkG				: std_logic;							-- SysClk 50 MHz after BUFG
	signal	UserClk				: std_logic;							-- User clock (frequency set in UserClkGen)
	signal	UserClkLocked		: std_logic;							-- UserClkGen locked
	signal	Clk					: std_logic;							-- PS clock 150 MHz
	signal	VidClk				: std_logic;							-- video clock 65 MHz

	-- Input flip-flop
	signal	rStartButton		: std_logic;							-- Button pin

	-- Reset (UserClk domain)
	signal	MAxiRstB			: std_logic;							-- PS Master AXI Reset
	signal	rPSRstB				: std_logic;							-- MAxiRstB on UserClk domain
	-- Reset debounce (UserClk domain)
	signal	rRstCnt				: std_logic_vector( 22 downto 0 );		-- Reset counter for debouncing
	signal	RstB				: std_logic;							-- Reset (active low): rst_button debounced, low while UserClkGen is not locked
	signal	rst					: std_logic;							-- active high reset for FIFOs

	-- Start button debounce
	signal	rStartCnt			: std_logic_vector( 22 downto 0 );		-- Start button counter for debouncing
	signal	rStartPulse			: std_logic;							-- 1-clock pulse after Button is held low for 2^22 clocks (TestPatt Start)

	-- TestPatt to UserWrDdr (UserClk domain)
	signal	T2UWrEn				: std_logic;							-- write enable
	signal	T2UWrData			: std_logic_vector( 31 downto 0 );		-- HDMIFfWrData padded with 0
	signal	T2UWrCnt			: std_logic_vector( 15 downto 0 );		-- U2DWrFf write count, from UserWrDdr
	signal	HDMIFfWrData		: std_logic_vector( 23 downto 0 );		-- RGB data from TestPatt

	-- U2DCmdFf
	signal	U2DCmdFfWrCnt		: std_logic_vector( 7 downto 0 );		-- write count, padded with 1
	signal	U2DCmdFfWrDataCnt	: std_logic_vector( 4 downto 0 );		-- write count, padded with 1
	signal	U2DCmdFfWrEn		: std_logic;
	signal	U2DCmdFfWrData		: std_logic_vector( 21 downto 0 );
	signal	U2DCmdFfEmpty		: std_logic;
	signal	U2DCmdFfRdEn		: std_logic;
	signal	U2DCmdFfRdData		: std_logic_vector( 21 downto 0 );

	-- U2DDataFf
	signal	U2DDataFfWrCnt		: std_logic_vector( 15 downto 0 );		-- write count padded with 1
	signal	U2DDataFfWrDataCnt	: std_logic_vector( 7 downto 0 );		-- write count
	signal	U2DDataFfWrEn		: std_logic;							-- write enable
	signal	U2DDataFfWrData		: std_logic_vector( 31 downto 0 );		-- write data
	signal	U2DDataFfRdCnt		: std_logic_vector( 15 downto 0 );		-- read count padded with 0
	signal	U2DDataFfRdDataCnt	: std_logic_vector( 6 downto 0 );		-- read count
	signal	U2DDataFfRdEn		: std_logic;							-- read enable
	signal	U2DDataFfRdData		: std_logic_vector( 63 downto 0 );		-- read data

	-- D2UCmdFf
	signal	D2UCmdFfWrCnt		: std_logic_vector( 7 downto 0 );		-- write count, padded with 1
	signal	D2UCmdFfWrDataCnt	: std_logic_vector( 4 downto 0 );		-- write count
	signal	D2UCmdFfWrEn		: std_logic;							-- write enable
	signal	D2UCmdFfWrData		: std_logic_vector( 21 downto 0 );		-- write data
	signal	D2UCmdFfEmpty		: std_logic;							-- empty
	signal	D2UCmdFfRdEn		: std_logic;							-- read enable
	signal	D2UCmdFfRdData		: std_logic_vector( 21 downto 0 );		-- read data

	-- D2UDataFf
	signal	D2UDataFfWrCnt		: std_logic_vector( 15 downto 0 );		-- write count padded with 1
	signal	D2UDataFfWrDataCnt	: std_logic_vector( 6 downto 0 );		-- write count
	signal	D2UDataFfWrEn		: std_logic;							-- write enable
	signal	D2UDataFfWrData		: std_logic_vector( 63 downto 0 );		-- write data
	signal	D2UDataFfEmpty		: std_logic;							-- empty
	signal	D2UDataFfRdEn		: std_logic;							-- read enable
	signal	D2UDataFfRdData		: std_logic_vector( 31 downto 0 );		-- read data

	-- URd2HFf
	signal	URd2HFfWrEn			: std_logic;							-- write enable
	signal	URd2HFfWrData		: std_logic_vector( 31 downto 0 );		-- write data
	signal	URd2HFfWrCnt		: std_logic_vector( 15 downto 0 );		-- write count padded with 1
	signal	URd2HFfWrDataCnt	: std_logic_vector( 8 downto 0 );		-- write count
	signal	URd2HFfRdEn			: std_logic;							-- read enable
	signal	URd2HFfRdData		: std_logic_vector( 31 downto 0 );		-- read data
	signal	URd2HFfEmpty		: std_logic;							-- empty

	-- VIO as Dipswitch
	signal	DipSwitch			: std_logic_vector( 1 downto 0 );

	-- HDMI
	signal	VidClkLocked		: std_logic;							-- Video clock locked
	signal	VidClkLocked_cdc	: std_logic;							-- VidClkLocked via CDC
	signal	HDMIOen				: std_logic;							-- HDMI output enable from rgb2dvi (always '1')
	signal	rHDMIOnB			: std_logic;							-- HDMI started and video clock locked (LED(0))

	-- Memory Init
	signal	MemInitDone			: std_logic;							-- DDR ready for PL access (UserClk domain)

	-- HDMI
	signal	HDMIEnable			: std_logic;							-- HDMI Enable

begin

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------

	-- HDMI Control
	hdmi_oen					<= HDMIOen;

	-- LED
	LED(0)						<= rHDMIOnB;		-- active low: on while HDMI is running
	LED(3 downto 1)				<= (others=>'1');	-- not used

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------

	-----------------------------------------------------
	-- Internal assignment
	rst							<= not RstB;

	-----------------------------------------------------
	-- Input flip-flop (UserClk domain)

	u_InputFF : Process (UserClk) Is
	Begin
		if ( rising_edge(UserClk) ) then
			rStartButton	<= Button;
		end if;
	End Process u_InputFF;

	-----------------------------------------------------
	-- HDMI status for LED(0) (UserClk domain)

	u_VidClkLocked_cdc : cdc_sync Generic map (STAGES=>2)
	Port map ( clk_out=>UserClk, async_in=>VidClkLocked, sync_out=>VidClkLocked_cdc);

	u_rHDMIOnB : Process (UserClk) Is
	Begin
		if ( rising_edge(UserClk) ) then
			if ( RstB='0' ) then
				rHDMIOnB	<= '1';
			else
				if ( HDMIEnable='1' and VidClkLocked_cdc='1' ) then
					rHDMIOnB	<= '0';
				else
					rHDMIOnB	<= '1';
				end if;
			end if;
		end if;
	End Process u_rHDMIOnB;

	-----------------------------------------------------
	-- Reset Debounce

	u_rPSRstB : cdc_sync Generic map (STAGES=>2)
	Port map ( clk_out=>UserClk, async_in=>MAxiRstB, sync_out=>rPSRstB);

	-- Counter for reset debouncing, held at 0 while PS reset is released or UserClkGen is not locked
	u_rRstCnt : Process (UserClk) Is
	Begin
		if ( rising_edge(UserClk) ) then
			if ( rPSRstB='0' or UserClkLocked='0' ) then
				rRstCnt(22 downto 0)	<= (others=>'0');
			else
				if ( rRstCnt(22)='1' ) then
					rRstCnt(22 downto 0)	<= rRstCnt(22 downto 0);
				else
					rRstCnt(22 downto 0)	<= rRstCnt(22 downto 0) + 1;
				end if;
			end if;
		end if;
	End Process u_rRstCnt;

	-- RstB sync with UserClk
	RstB	<= rRstCnt(22);

	-----------------------------------------------------
	-- Debounce Button

	-- Counter for button debouncing, counts while Button is pressed
	u_rStartCnt : Process (UserClk) Is
	Begin
		if ( rising_edge(UserClk) ) then
			if ( RstB='0' ) then
				rStartCnt(22 downto 0)	<= (others=>'0');
			else
				if ( rStartButton='0' ) then
					if ( rStartCnt(22)='1' ) then
						rStartCnt(22 downto 0)	<= rStartCnt(22 downto 0);
					else
						rStartCnt(22 downto 0)	<= rStartCnt(22 downto 0) + 1;
					end if;
				else
					rStartCnt(22 downto 0)	<= (others=>'0');
				end if;
			end if;
		end if;
	End Process u_rStartCnt;

	-- Start pulse: 1 clock when rButtonCnt(22) rises
	u_rStartPulse : Process (UserClk) Is
	Begin
		if ( rising_edge(UserClk) ) then
			if ( RstB='0' ) then
				rStartPulse	<= '0';
			else
				-- Last value before holding at 40_0000h
				if ( rStartCnt(21 downto 0)=("11"&x"FFFFF") ) then
					rStartPulse	<= '1';
				else
					rStartPulse	<= '0';
				end if;
			end if;
		end if;
	End Process u_rStartPulse;

	-----------------------------------------------------
	-- Component Mapping

	-- SysClk global buffer, shared by UserClkGen, video_clock and HDMI logic
	u_SysClkBufg : BUFG
	Port Map
	(
		I					=> SysClk				,
		O					=> SysClkG
	);

	-- User clock: the frequency is set in IP UserClkGen and may be changed
	-- to find the highest clock that the user logic can meet
	u_UserClkGen : UserClkGen
	Port Map
	(
		clk_in1				=> SysClkG				,
		clk_out1			=> UserClk				,
		reset				=> '0'					,
		locked				=> UserClkLocked
	);

	-- Dipswitch from VIO
	u_vio_0 : vio_0
	Port Map(
		clk					=> UserClk				,
		probe_out0			=> DipSwitch
	);

	-- Test pattern generator
	u_TestPatt : TestPatt
	Port Map
	(
		RstB				=> RstB					,
		Clk					=> UserClk				,

		Start				=> rStartPulse			,
		DipSwitch			=> DipSwitch			,

		HDMIFfWrEn			=> T2UWrEn				,
		HDMIFfWrData		=> HDMIFfWrData			,
		HDMIFfWrCnt			=> T2UWrCnt
	);

	-- TestPatt RGB (24 bit) padded to 32 bit
	T2UWrData(31 downto 0)		<= x"00" & HDMIFfWrData(23 downto 0);
	-- 1-Padded
	U2DCmdFfWrCnt(7 downto 0)	<= "111" & U2DCmdFfWrDataCnt(4 downto 0);
	-- 1-Padded
	U2DDataFfWrCnt(15 downto 0)	<= x"FF" & U2DDataFfWrDataCnt(7 downto 0);
	-- 0-Padded
	U2DDataFfRdCnt(15 downto 0)	<= x"00" & '0' & U2DDataFfRdDataCnt(6 downto 0);

	-- User Write DDR
	u_UserWrDdr : UserWrDdr
	Port Map
	(
		RstB				=> RstB					,
		Clk					=> UserClk				,
		
		DipSwitch			=> DipSwitch			,	--Added

		MemInitDone			=> MemInitDone			,

		U2DCmdFfWrCnt		=> U2DCmdFfWrCnt		,
		U2DCmdFfWrEn		=> U2DCmdFfWrEn			,
		U2DCmdFfWrData		=> U2DCmdFfWrData		,

		U2DDataFfWrCnt		=> U2DDataFfWrCnt		,
		U2DDataFfWrEn		=> U2DDataFfWrEn		,
		U2DDataFfWrData		=> U2DDataFfWrData		,

		T2UWrEn				=> T2UWrEn				,
		T2UWrData			=> T2UWrData			,
		T2UWrCnt			=> T2UWrCnt
	);

	-- Async FIFO from UserWrDdr (UserClk) to MtDdrWr (Clk)
	u_U2DCmdFf : asynfifo32x22
	Port Map
	(
		wr_clk				=> UserClk				,
		rd_clk				=> Clk					,
		rst					=> rst					,

		wr_en				=> U2DCmdFfWrEn			,
		din					=> U2DCmdFfWrData		,
		wr_data_count		=> U2DCmdFfWrDataCnt	,

		rd_en				=> U2DCmdFfRdEn			,
		dout				=> U2DCmdFfRdData		,
		rd_data_count		=> open					,

		full				=> open					,
		empty				=> U2DCmdFfEmpty
	);

	-- Async FIFO from UserWrDdr (UserClk) to MtDdrWr (Clk)
	u_U2DDataFf : fifo256x32to64
	Port Map
	(
		wr_clk				=> UserClk				,
		rd_clk				=> Clk					,
		rst					=> rst					,

		wr_en				=> U2DDataFfWrEn		,
		din					=> U2DDataFfWrData		,
		wr_data_count		=> U2DDataFfWrDataCnt	,

		rd_en				=> U2DDataFfRdEn		,
		dout				=> U2DDataFfRdData		,
		rd_data_count		=> U2DDataFfRdDataCnt	,

		full				=> open					,
		empty				=> open					,
		wr_rst_busy			=> open					,
		rd_rst_busy			=> open
	);

	-- Master DDR
	u_MtDdr : MtDdr
	Port Map
	(
		UserClk				=> UserClk				,
		RstB				=> RstB					,

		MAxiRstB			=> MAxiRstB				,
		Clk					=> Clk					,

		DDR_addr			=> DDR_addr				,
		DDR_ba				=> DDR_ba				,
		DDR_cas_n			=> DDR_cas_n			,
		DDR_ck_n			=> DDR_ck_n				,
		DDR_ck_p			=> DDR_ck_p				,
		DDR_cke				=> DDR_cke				,
		DDR_cs_n			=> DDR_cs_n				,
		DDR_dm				=> DDR_dm				,
		DDR_dq				=> DDR_dq				,
		DDR_dqs_n			=> DDR_dqs_n			,
		DDR_dqs_p			=> DDR_dqs_p			,
		DDR_odt				=> DDR_odt				,
		DDR_ras_n			=> DDR_ras_n			,
		DDR_reset_n			=> DDR_reset_n			,
		DDR_we_n			=> DDR_we_n				,

		FIXED_IO_ddr_vrn	=> FIXED_IO_ddr_vrn		,
		FIXED_IO_ddr_vrp	=> FIXED_IO_ddr_vrp		,
		FIXED_IO_mio		=> FIXED_IO_mio			,
		FIXED_IO_ps_clk		=> FIXED_IO_ps_clk		,
		FIXED_IO_ps_porb	=> FIXED_IO_ps_porb		,
		FIXED_IO_ps_srstb	=> FIXED_IO_ps_srstb	,

		MemInitDone			=> MemInitDone			,

		U2DCmdFfEmpty		=> U2DCmdFfEmpty		,
		U2DCmdFfRdEn		=> U2DCmdFfRdEn			,
		U2DCmdFfRdData		=> U2DCmdFfRdData		,

		U2DDataFfRdEn		=> U2DDataFfRdEn		,
		U2DDataFfRdData		=> U2DDataFfRdData		,
		U2DDataFfRdCnt		=> U2DDataFfRdCnt		,

		D2UCmdFfEmpty		=> D2UCmdFfEmpty		,
		D2UCmdFfRdEn		=> D2UCmdFfRdEn			,
		D2UCmdFfRdData		=> D2UCmdFfRdData		,

		D2UDataFfWrEn		=> D2UDataFfWrEn		,
		D2UDataFfWrData		=> D2UDataFfWrData		,
		D2UDataFfWrCnt		=> D2UDataFfWrCnt
	);

	-- 1-Padded
	D2UCmdFfWrCnt(7 downto 0)	<= "111" & D2UCmdFfWrDataCnt(4 downto 0);
	-- 1-Padded
	D2UDataFfWrCnt(15 downto 0)	<= x"FF" & '1' & D2UDataFfWrDataCnt(6 downto 0);
	-- 1-Padded
	URd2HFfWrCnt(15 downto 0)	<= x"F" & "111" & URd2HFfWrDataCnt(8 downto 0);

	-- Async FIFO from UserRdDdr (UserClk) to MtDdrRd (Clk)
	u_D2UCmdFf : asynfifo32x22
	Port Map
	(
		wr_clk				=> UserClk				,
		rd_clk				=> Clk					,
		rst					=> rst					,

		wr_en				=> D2UCmdFfWrEn			,
		din					=> D2UCmdFfWrData		,
		wr_data_count		=> D2UCmdFfWrDataCnt	,

		rd_en				=> D2UCmdFfRdEn			,
		dout				=> D2UCmdFfRdData		,
		rd_data_count		=> open					,

		full				=> open					,
		empty				=> D2UCmdFfEmpty
	);

	-- Async FIFO from MtDdrRd (Clk) to UserRdDdr (UserClk)
	u_D2UDataFf : fifo128x64to32
	Port Map
	(
		wr_clk				=> Clk					,
		rd_clk				=> UserClk				,
		rst					=> rst					,

		din					=> D2UDataFfWrData		,
		wr_en				=> D2UDataFfWrEn		,
		wr_data_count		=> D2UDataFfWrDataCnt	,

		rd_en				=> D2UDataFfRdEn		,
		dout				=> D2UDataFfRdData		,

		full				=> open					,
		empty				=> D2UDataFfEmpty		,
		wr_rst_busy			=> open					,
		rd_rst_busy			=> open
	);

	-- User Read DDR
	u_UserRdDdr : UserRdDdr
	Port Map
	(
		RstB				=> RstB					,
		Clk					=> UserClk				,

		DipSwitch			=> DipSwitch			,

		HDMIEnable			=> HDMIEnable			,

		MemInitDone			=> MemInitDone			,

		D2UCmdFfWrCnt		=> D2UCmdFfWrCnt		,
		D2UCmdFfWrEn		=> D2UCmdFfWrEn			,
		D2UCmdFfWrData		=> D2UCmdFfWrData		,

		D2UDataFfEmpty		=> D2UDataFfEmpty		,
		D2UDataFfRdEn		=> D2UDataFfRdEn		,
		D2UDataFfRdData		=> D2UDataFfRdData		,

		URd2HFfWrEn			=> URd2HFfWrEn			,
		URd2HFfWrData		=> URd2HFfWrData		,
		URd2HFfWrCnt		=> URd2HFfWrCnt
	);

	-- Async FIFO from UserRdDdr (UserClk) to HDMI (VidClk)
	u_URd2HFf : fifo512x32to32
	Port Map
	(
		wr_clk				=> UserClk				,
		rd_clk				=> VidClk				,
		rst					=> rst					,

		din					=> URd2HFfWrData		,
		wr_en				=> URd2HFfWrEn			,
		wr_data_count		=> URd2HFfWrDataCnt		,

		rd_en				=> URd2HFfRdEn			,
		dout				=> URd2HFfRdData		,

		full				=> open					,
		empty				=> URd2HFfEmpty			,
		wr_rst_busy			=> open					,
		rd_rst_busy			=> open
	);

	-- HDMI top module
	-- Note: RstB is created on UserClk domain
	u_HDMI : HDMI
	Port Map
	(
		rst_n				=> RstB					,
		sys_clk				=> SysClkG				,
		video_clk			=> VidClk				,

		HDMIEnable			=> HDMIEnable			,

		hdmi_oen			=> HDMIOen				,
		TMDS_clk_n			=> TMDS_clk_n			,
		TMDS_clk_p			=> TMDS_clk_p			,
		TMDS_data_n			=> TMDS_data_n			,
		TMDS_data_p			=> TMDS_data_p			,

		RdFfRdEn			=> URd2HFfRdEn			,
		RdFfEmpty			=> URd2HFfEmpty			,
		RdFfRdData			=> URd2HFfRdData		,

		VidClkLocked		=> VidClkLocked
	);

End Architecture rtl;
