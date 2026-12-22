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


Begin


----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------


----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------


End Architecture rtl;