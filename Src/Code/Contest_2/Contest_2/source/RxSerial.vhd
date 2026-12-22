----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
-- Filename     RxSerial.vhd
-- Title        UART Receiver
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         UART format: 8 data bits (LSB first), no parity, 1 stop bit.

-- Version      1.00
-- Author       Ch.Parama
-- Date         2026/12/11
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity RxSerial Is
	Port
	(
		RstB			: in	std_logic;							-- Reset (active low)
		Clk				: in	std_logic;

		SerDataIn		: in	std_logic;

		-- RxFf I/F
		RxFfFull		: in	std_logic;
		RxFfWrData		: out	std_logic_vector( 7 downto 0 );
		RxFfWrEn		: out	std_logic
	);
End Entity RxSerial;

Architecture rtl Of RxSerial Is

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
