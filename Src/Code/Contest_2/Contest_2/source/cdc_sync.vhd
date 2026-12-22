----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

Entity cdc_sync Is
	Generic
	(
		STAGES		: integer := 2 -- 2 or 3 stages is standard
	);
	Port
	(
		clk_out		: in	std_logic;
		async_in	: in	std_logic;
		sync_out	: out	std_logic
	);
End Entity cdc_sync;

Architecture rtl of cdc_sync Is

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------

	-- Synchronization shift register
	signal	sync_reg		: std_logic_vector(STAGES - 1 downto 0) := (others => '0');

	-- Declare and apply ASYNC_REG attribute to the entire vector
	attribute	ASYNC_REG : string;
	attribute	ASYNC_REG of sync_reg : signal is "TRUE";

Begin

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------

	sync_out	<= sync_reg(STAGES - 1);

----------------------------------------------------------------------------------
-- DFF
----------------------------------------------------------------------------------

	u_rsync: Process (clk_out) Is
	Begin
		if ( rising_edge(clk_out) ) then
			sync_reg	<= sync_reg(STAGES - 2 downto 0) & async_in;
		end if;
	End Process u_rsync;

end architecture rtl;