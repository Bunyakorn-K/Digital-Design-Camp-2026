----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
-- Filename     Contest2.vhd
-- Title        Top Module
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.
-- Syntax       VHDL
-- Note         Clock domains
--              - UserClk  (UserClkGen from SysClk)           : UserWrDdr, UserRdDdr, VIO, reset
--              - Clk      (PS clock 150 MHz)                 : MtDdrWr, MtDdrRd (inside MtDdr)
--              - VidClk   (65 MHz, video_clock from SysClk)  : HDMI DataConv/rgb2dvi
--              - SysClkG  (50 MHz, SysClk after BUFG)        : HDMIReq/HDMIBusy logic in HDMI, debug hub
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

Entity Contest2 Is
	Port
	(
		-- User Interface
		LED					: out	std_logic_vector( 3 downto 0 );		-- Active low. LED(0): HDMI running, LED(1): UART activity,
																		-- LED(3:2): not used
		SysClk				: in	std_logic;							-- PL clock 50 MHz

		-- UART
		RxSerData			: in	std_logic;							-- UART RX from PC (8N1)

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
End Entity Contest2;

Architecture rtl of Contest2 Is

----------------------------------------------------------------------------------
-- Component declaration
----------------------------------------------------------------------------------

	-- User clock generator
	Component UserClkGen Is
	Port
	(
		clk_in1				: in	std_logic;						-- 50 MHz from BUFG
		clk_out1			: out	std_logic;						-- UserClk (frequency set in UserClkGen)
		reset				: in	std_logic;						-- active high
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
		probe_out0			: out	std_logic_vector( 1 downto 0 )	-- Dipswitch
	);
	End Component vio_0;

	Component UserWrDdr Is
	Port
	(
		RstB			: in	std_logic;							-- Reset (active low), PL Key 1 debounced
		Clk				: in	std_logic;							-- UserClk (frequency set in UserClkGen)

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

	-- Reset (UserClk domain)
	signal	MAxiRstB			: std_logic;							-- PS Master AXI Reset
	signal	rPSRstB				: std_logic;							-- MAxiRstB on UserClk domain
	-- Reset debounce (UserClk domain)
	signal	rRstCnt				: std_logic_vector( 22 downto 0 );		-- Reset counter for debouncing
	signal	RstB				: std_logic;							-- Reset (active low): rst_button debounced, low while UserClkGen is not locked

	-- VIO as Dipswitch
	signal	DipSwitch			: std_logic_vector( 1 downto 0 );

begin

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------


----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------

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
		FIXED_IO_ps_srstb	=> FIXED_IO_ps_srstb

		-- MemInitDone			=> 						,

		-- U2DCmdFfEmpty		=> 						,
		-- U2DCmdFfRdEn		=> 						,
		-- U2DCmdFfRdData		=> 						,

		-- U2DDataFfRdEn		=> 						,
		-- U2DDataFfRdData		=> 						,
		-- U2DDataFfRdCnt		=> 						,

		-- D2UCmdFfEmpty		=> 						,
		-- D2UCmdFfRdEn		=> 						,
		-- D2UCmdFfRdData		=> 						,

		-- D2UDataFfWrEn		=> 						,
		-- D2UDataFfWrData		=> 						,
		-- D2UDataFfWrCnt		=> 				
	);

End Architecture rtl;
