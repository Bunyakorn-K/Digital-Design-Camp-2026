----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
-- Filename     Test1.vhd
-- Title        Top
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      
-- Author       
-- Date         
-- Remark       
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY Test1 IS
	PORT (
		Clk : IN STD_LOGIC;
		RstB : IN STD_LOGIC;

		HdDataIn : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
		HdDataInValid : IN STD_LOGIC;

		HdDataOut : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
		HdDataOutValid : OUT STD_LOGIC
	);
END ENTITY Test1;

ARCHITECTURE rtl OF Test1 IS

	----------------------------------------------------------------------------------
	-- Signal declaration
	----------------------------------------------------------------------------------
	SIGNAL rHdDataIn0 : STD_LOGIC_VECTOR(7 DOWNTO 0);
	SIGNAL rHdDataIn1 : STD_LOGIC_VECTOR(7 DOWNTO 0);
	SIGNAL rHdDataInvalid0 : STD_LOGIC;
	SIGNAL rCnt8 : STD_LOGIC_VECTOR(2 DOWNTO 0);

BEGIN
	----------------------------------------------------------------------------------
	-- Output assignment
	----------------------------------------------------------------------------------

	----------------------------------------------------------------------------------
	-- DFF 
	----------------------------------------------------------------------------------
	--Delay data
	u_rHdDataIn0 : PROCESS (clk) IS
	BEGIN
		IF (rising_edge(Clk)) THEN
			rHdDataIn1 <= rHdDataIn0;
			rHdDataIn0 <= HdDataIn;
		END IF;
	END PROCESS u_rHdDataIn0;

	--Delay valid
	u_rHdDataInValid0 : PROCESS (Clk) IS
	BEGIN
		IF (rising_edge(Clk)) THEN
			--Control signal should have reset condition
			IF (RstB = '0') THEN
				rHdDataInvalid0 <= '0';
			ELSE
				rHdDataInvalid0 <= HdDataInValid;
			END IF;
		END IF;
	END PROCESS u_rHdDataInValid0;

	u_rCnt8 : PROCESS (Clk) IS
	BEGIN
		IF (rising_edge(Clk)) THEN
			IF (rHdDataInvalid0 = '1') THEN
				rCnt8(2 DOWNTO 0) <= rCnt8(2 DOWNTO 0) + 1;
			ELSE
				rCnt8(2 DOWNTO 0) <= "000";
			END IF;
		END IF;
	END PROCESS u_rCnt8;

END ARCHITECTURE rtl;