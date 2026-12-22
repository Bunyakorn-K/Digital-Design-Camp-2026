----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
-- Filename     UserRdDdr.vhd
-- Title        User Read from DDR
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.
-- Syntax       VHDL
-- Note         All ports are in UserClk domain.
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity UserRdDdr Is
	Port
	(
		RstB			: in	std_logic;							-- Reset (active low), PL Key 1 debounced
		Clk				: in	std_logic;							-- UserClk (frequency set in UserClkGen)

		DipSwitch		: in 	std_logic_vector( 1 downto 0 );		-- VIO, selects frame buffer to display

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
End Entity UserRdDdr;

Architecture rtl Of UserRdDdr Is

----------------------------------------------------------------------------------
-- Component declaration
----------------------------------------------------------------------------------


----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------
	-- Constants (prefix: c)
	-- 1 Burst = 32 words = 128B, 1 Image = 24,576 bursts = 0x6000 (0x00000 to 0x05FFF)
	constant cImgBurstMax	: std_logic_vector( 19 downto 0 )	:= x"05FFF";	-- 24,575
	constant cCmdFfLimit	: std_logic_vector( 7 downto 0 )	:= x"FC";		-- 28 (1-padded: "111" & "11100")

	-- State type (state names prefix: st, signal suffix: State)
	type tRdState is
	(
		stWaitInit,
		stIdle
	);
	signal	rRdState		: tRdState;

	-- Internal signals (w: combinational, r: flip-flop, suffix: Cnt for counter)
	signal	rBurstCnt		: std_logic_vector( 19 downto 0 );	-- 0 to 0x05FFF per image
	signal	wD2UCmdFfWrEn	: std_logic;							-- D2UCmdFf write enable
	signal	wD2UDataFfRdEn	: std_logic;							-- D2URdFf read enable
	signal	rURd2HFfWrEn	: std_logic;							-- 1-clock delay of wD2UDataFfRdEn

Begin

----------------------------------------------------------------------------------
-- Combination
----------------------------------------------------------------------------------
	-- Issue read command whenever in stIdle and D2UCmdFf has safe free space
	wD2UCmdFfWrEn	<= '1' when ( rRdState=stIdle and D2UCmdFfWrCnt < cCmdFfLimit ) else '0';

	-- Read D2URdFf when it has data and URd2HFf has at least 16 free entries
	-- (URd2HFfWrCnt(15 downto 4) all ones means write count >= 496 of 512)
	wD2UDataFfRdEn	<= '1' when ( rRdState=stIdle and D2UDataFfEmpty='0' and URd2HFfWrCnt(15 downto 4)/=x"FFF" ) else '0';

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------
	-- Enable HDMI output once DDR initialization is done
	HDMIEnable		<= '1' when ( rRdState=stIdle ) else '0';

	-- Read Command FIFO output (Top 2 bits from DipSwitch select Image #1..#4)
	D2UCmdFfWrEn	<= wD2UCmdFfWrEn;
	D2UCmdFfWrData	<= DipSwitch & rBurstCnt;

	-- Read Data FIFO & HDMI FIFO outputs
	D2UDataFfRdEn	<= wD2UDataFfRdEn;
	URd2HFfWrEn		<= rURd2HFfWrEn;
	URd2HFfWrData	<= D2UDataFfRdData;

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------
	-- 1 Process 1 Signal: rRdState (Wait for DDR initialization then stay in stIdle)
	u_rRdState : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rRdState	<= stWaitInit;
			else
				case rRdState is
					when stWaitInit =>
						if ( MemInitDone='1' ) then
							rRdState	<= stIdle;
						else
							rRdState	<= rRdState;
						end if;

					when stIdle =>
						rRdState	<= stIdle;

					when others =>
						rRdState	<= stWaitInit;
				end case;
			end if;
		end if;
	End Process u_rRdState;

	-- 1 Process 1 Signal: rBurstCnt (0 to 0x05FFF, wraps back to 0 for next frame)
	u_rBurstCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rBurstCnt	<= (others => '0');
			else
				if ( rRdState=stWaitInit ) then
					rBurstCnt	<= (others => '0');
				else
					if ( wD2UCmdFfWrEn='1' ) then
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

	-- 1 Process 1 Signal: rURd2HFfWrEn (D2URdFf is a standard FIFO: data is valid 1 clock after RdEn)
	u_rURd2HFfWrEn : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rURd2HFfWrEn	<= '0';
			else
				rURd2HFfWrEn	<= wD2UDataFfRdEn;
			end if;
		end if;
	End Process u_rURd2HFfWrEn;

End Architecture rtl;
