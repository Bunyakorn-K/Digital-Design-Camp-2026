library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity RxSerial Is
Port(
	RstB		: in	std_logic;
	Clk			: in	std_logic;
	
	SerDataIn	: in	std_logic;
	
	RxFfFull	: in	std_logic;
	RxFfWrData	: out	std_logic_vector( 7 downto 0 );
	RxFfWrEn	: out	std_logic
);
End Entity RxSerial;

Architecture rtl Of RxSerial Is

----------------------------------------------------------------------------------
-- Constant declaration
----------------------------------------------------------------------------------
	constant cBaudFull : std_logic_vector( 9 downto 0 ) := conv_std_logic_vector( 868, 10 );
	constant cBaudHalf : std_logic_vector( 9 downto 0 ) := conv_std_logic_vector( 434, 10 );
	
----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------
	type SerStateType is ( stIdle, stStart, stData, stStop );
	
	signal rState : SerStateType;
	signal	rSerDataIn	: std_logic;
	signal rBaudCnt : std_logic_vector( 9 downto 0 );
	signal rBaudEnd : std_logic;
	signal rDataCnt : std_logic_vector( 2 downto 0 );
	signal rRxFfWrData : std_logic_vector( 7 downto 0 );
	signal rRxFfWrEn : std_logic;

Begin

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------
	RxFfWrData <= rRxFfWrData;
	RxFfWrEn <= rRxFfWrEn;

----------------------------------------------------------------------------------
-- DFF 
----------------------------------------------------------------------------------
	-- 1. Sync External SerDataIn to 100 MHz Clk (1DFF)
	u_rSerDataIn : Process( Clk ) Is
	Begin
		if ( rising_edge( Clk ) ) then
			if (RstB = '0' ) then
				rSerDataIn <= '1';
			else
				rSerDataIn <= SerDataIn;
			end if;
		end if;
	End Process u_rSerDataIn;
	
	-- 2. FSM Control Receiving Phase
	-- 2. FSM Control Receiving Phase
	u_rState : Process( Clk ) Is
	Begin
		if ( rising_edge( Clk ) ) then
			if ( RstB = '0' ) then
				rState <= stIdle;
			else
				case ( rState ) is
					when stIdle =>
						if ( rSerDataIn = '0' ) then
							rState <= stStart;
						end if;

					when stStart =>
						if ( rBaudEnd = '1' ) then
							if ( rSerDataIn = '0' ) then
								rState <= stData;	-- Valid start bit at midpoint
							else
								rState <= stIdle;	-- Noise / false start
							end if;
						end if;

					when stData =>
						if ( rBaudEnd = '1' and rDataCnt = 7 ) then
							rState <= stStop;
						end if;

					when stStop =>
						if ( rBaudEnd = '1' ) then
							rState <= stIdle;
						end if;

					when others =>
						rState <= stIdle;
				end case;
			end if;
		end if;
	End Process u_rState;
	
	-- 3. Baud Rate Counter (Load 434 Once Is stIdle, Then Reload 868 On Every rBaudEnd)
	u_rBaudCnt : Process( Clk ) Is
	Begin
		if ( rising_edge( Clk ) ) then
			if ( RstB = '0' ) then
				rBaudCnt <= cBaudHalf;
			elsif ( rState = stIdle ) then
				rBaudCnt <= cBaudHalf;
			elsif ( rBaudEnd = '1' ) then
				rBaudCnt <= cBaudFull;
			else
				rBaudCnt <= rBaudCnt - 1;
			end if;
		end if;
	End Process u_rBaudCnt;
	
	-- 4. Baud End Tick (1-Clk Pulse Exactly When rBaudCnt Reaches 1)
	u_rBaudEnd : Process( Clk ) Is
	Begin
		if ( rising_edge( Clk ) ) then
			if ( RstB = '0' ) then
				rBaudEnd <= '0';
			elsif ( rState = stIdle ) then
				rBaudEnd <= '0';
			elsif ( rBaudCnt = 2 ) then
				rBaudEnd <= '1';
			else
				rBaudEnd <= '0';
			end if;
		end if;
	End Process u_rBaudEnd;
	
	-- 5. Data Bit Counter (0 to 7)
	u_rDataCnt : Process( Clk ) Is
	Begin
		if ( rising_edge( Clk ) ) then
			if ( RstB = '0' ) then
				rDataCnt <= (others => '0' );
			elsif ( rState = stData ) then
				if ( rBaudEnd = '1' ) then
					rDataCnt <= rDataCnt + 1;
				end if;
			else
				rDataCnt <= ( others => '0' );
			end if;
		end if;
	End Process u_rDataCnt;
	
	-- 6. Shift Register (LSB First -> Shift Right, Insert At MSB)
	u_rRxFfWrData : Process( Clk ) Is
	Begin
		if ( rising_edge( Clk ) ) then
			if ( RstB = '0' ) Then
				rRxFfWrData <= ( others => '0' );
			elsif ( rState = stData and rBaudEnd = '1' ) Then
				rRxFfWrData <= rSerDataIn & rRxFfWrData( 7 downto 1 );
			end if;
		end if;
	End Process u_rRxFfWrData;
	
	-- 7. FIFO Write Enable (1-Clk Pulse At Center Of Stop Bit If Valid & Not Full)
	u_rRxFfWrEn : Process( Clk ) Is
	Begin
		if ( rising_edge( Clk ) ) then
			if ( RstB = '0' ) then
				rRxFfWrEn <= '0';
			elsif ( rState = stStop and rBaudEnd = '1' and rSerDataIn = '1' and RxFfFull = '0' ) then
				rRxFfWrEn <= '1';
			else
				rRxFfWrEn <= '0';
			end if;
		end if;
	End Process u_rRxFfWrEn;
	
End Architecture rtl;