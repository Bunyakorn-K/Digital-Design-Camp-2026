----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
-- Filename     UserWrDdr.vhd
-- Title        User Write to DDR
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.
-- Syntax       VHDL
-- Note         All ports run in UserClk domain.
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity UserWrDdr Is
	Port
	(
		RstB			: in	std_logic;							-- Reset (active low), PL Key 1 debounced
		Clk				: in	std_logic;							-- UserClk (frequency set in UserClkGen)

		DipSwitch		: in	std_logic_vector( 1 downto 0 );		-- VIO, selects frame buffer to write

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
End Entity UserWrDdr;

Architecture rtl Of UserWrDdr Is

----------------------------------------------------------------------------------
-- Component declaration
----------------------------------------------------------------------------------


----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------
	-- Constants (prefix: c)
	-- 1 Burst = 32 words = 128B, 1 Image = 24,576 bursts = 0x6000 (0x00000 to 0x05FFF)
	constant cBurstWordMax	: std_logic_vector( 4 downto 0 )	:= "11111";		-- 31
	constant cImgBurstMax	: std_logic_vector( 19 downto 0 )	:= x"05FFF";	-- 24,575
	constant cDataFfLimit	: std_logic_vector( 15 downto 0 )	:= x"FFE0";		-- 224 (1-padded: x"FF" & x"E0")
	constant cCmdFfLimit	: std_logic_vector( 7 downto 0 )	:= x"FC";		-- 28  (1-padded: "111" & "11100")

	-- State type (state names prefix: st, signal suffix: State)
	type tWrState is
	(
		stWaitInit,
		stIdle
	);
	signal	rWrState		: tWrState;

	-- Internal Counters & Address (prefix: r, suffix: Cnt for counter)
	signal	rWordCnt		: std_logic_vector( 4 downto 0 );	-- 0 to 31 per burst
	signal	rBurstCnt		: std_logic_vector( 19 downto 0 );	-- 0 to 0x05FFF per image

	-- Internal Enable / Handshake (prefix: w for combinational)
	signal	wCmdWrAllow		: std_logic;
	signal	wDataWrAllow	: std_logic;
	signal	wDataFfWrEn		: std_logic;
	signal	wCmdFfWrEn		: std_logic;

Begin

----------------------------------------------------------------------------------
-- Combination
----------------------------------------------------------------------------------
	-- Allow command write when in stIdle and Command FIFO has safe free space
	wCmdWrAllow		<= '1' when ( rWrState=stIdle and U2DCmdFfWrCnt < cCmdFfLimit ) else '0';

	-- Allow data write when Data FIFO has safe free space;
	-- on the last word of a burst (word #31), also require Command FIFO space
	-- so Data and Command stay synchronized
	wDataWrAllow	<= '1' when (
									rWrState=stIdle and
									U2DDataFfWrCnt < cDataFfLimit and
									( rWordCnt /= cBurstWordMax or wCmdWrAllow='1' )
								) else '0';

	-- Write Data FIFO (direct streaming to minimize latency)
	wDataFfWrEn		<= T2UWrEn and wDataWrAllow;

	-- Write Command FIFO (pulse 1 clock when word #31 is written)
	wCmdFfWrEn		<= wDataFfWrEn when ( rWordCnt = cBurstWordMax ) else '0';

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------
	-- Pass write data count directly back to TestPatt for backpressure
	T2UWrCnt		<= U2DDataFfWrCnt;

	U2DDataFfWrEn	<= wDataFfWrEn;
	U2DDataFfWrData	<= T2UWrData;

	U2DCmdFfWrEn	<= wCmdFfWrEn;
	U2DCmdFfWrData	<= DipSwitch & rBurstCnt;

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------
	-- 1 Process 1 Signal: rWrState (Wait for DDR initialization then stay in stIdle)
	u_rWrState : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rWrState	<= stWaitInit;
			else
				case rWrState is
					when stWaitInit =>
						if ( MemInitDone='1' ) then
							rWrState	<= stIdle;
						else
							rWrState	<= rWrState;
						end if;

					when stIdle =>
						rWrState	<= stIdle;

					when others =>
						rWrState	<= stWaitInit;
				end case;
			end if;
		end if;
	End Process u_rWrState;

	-- 1 Process 1 Signal: rWordCnt (0 to 31 per burst, holds value when paused / FIFO full)
	u_rWordCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rWordCnt	<= (others => '0');
			else
				if ( rWrState=stWaitInit ) then
					rWordCnt	<= (others => '0');
				else
					if ( wDataFfWrEn='1' ) then
						if ( rWordCnt = cBurstWordMax ) then
							rWordCnt	<= (others => '0');
						else
							rWordCnt	<= rWordCnt + '1';
						end if;
					else
						rWordCnt	<= rWordCnt;
					end if;
				end if;
			end if;
		end if;
	End Process u_rWordCnt;

	-- 1 Process 1 Signal: rBurstCnt (0 to 0x05FFF per image)
	u_rBurstCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rBurstCnt	<= (others => '0');
			else
				if ( rWrState=stWaitInit ) then
					rBurstCnt	<= (others => '0');
				else
					if ( wCmdFfWrEn='1' ) then
						if ( rBurstCnt = cImgBurstMax ) then
							rBurstCnt	<= (others => '0');
						else
							rBurstCnt	<= rBurstCnt + '1';
						end if;
					else
						rBurstCnt	<= rBurstCnt;
					end if;
				end if;
			end if;
		end if;
	End Process u_rBurstCnt;

End Architecture rtl;
