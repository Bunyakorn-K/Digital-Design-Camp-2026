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

	signal	wD2UDataFfRdEn	: std_logic;							-- D2URdFf read enable
	signal	rURd2HFfWrEn	: std_logic;							-- 1-clock delay of wD2UDataFfRdEn

Begin

----------------------------------------------------------------------------------
-- Combination
----------------------------------------------------------------------------------

	-- Read D2URdFf when it has data and URd2HFf has at least 16 free entries
	-- (URd2HFfWrCnt(15 downto 4) all ones means write count >= 496 of 512)
	wD2UDataFfRdEn	<= '1' when ( D2UDataFfEmpty='0' and URd2HFfWrCnt(15 downto 4)/=x"FFF" ) else '0';

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------

	D2UDataFfRdEn	<= wD2UDataFfRdEn;
	URd2HFfWrEn		<= rURd2HFfWrEn;

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------


	-- D2URdFf is a standard FIFO: data is valid 1 clock after RdEn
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