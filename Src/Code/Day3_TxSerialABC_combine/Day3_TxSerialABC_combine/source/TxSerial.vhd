library IEEE;
use IEEE.STD_LOGIC_1164.all;

Package PkgTxSerial Is
	type SerStateType is
	(
		stIdle ,
		stRdReq ,
		stWtData ,
		stWtEnd
	);
End Package PkgTxSerial;

library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;
use work.PkgTxSerial.all;
use work.PkgTxSerial.all;

Entity TxSerial Is
Port(
	RstB		: in	std_logic;
	Clk			: in	std_logic;
	
	TxFfEmpty	: in	std_logic;
	TxFfRdData	: in	std_logic_vector( 7 downto 0 );
	TxFfRdEn	: out	std_logic;
	
	SerDataOut	: out	std_logic
);
End Entity TxSerial;

Architecture rtl Of TxSerial Is

----------------------------------------------------------------------------------
-- Constant declaration
----------------------------------------------------------------------------------
	constant cBaudCnt : integer := 434;

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------
	
	signal rState : SerStateType;
	
	Signal rTxFfRdEn : std_logic_vector ( 1 downto 0 );
	signal rSerData : std_logic_vector ( 9 downto 0 );
	signal rBaudCnt : std_logic_vector( 9 downto 0 );
	signal rBaudEnd : std_logic;
	signal rDataCnt : std_logic_vector ( 3 downto 0 );

Begin

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------
	
	TxFfRdEn <= rTxFfRdEn(0);
	SerDataOut <= rSerData(0);

----------------------------------------------------------------------------------
-- DFF 
----------------------------------------------------------------------------------
	u_rBaudCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rBaudCnt <= conv_std_logic_vector(cBaudCnt, 10);
			else
				if ( rState = stWtEnd ) then
					if ( rBaudCnt=1 ) then
						rBaudCnt <= conv_std_logic_vector(cBaudCnt, 10);
					else
						rBaudCnt <= rBaudCnt - 1;
					End if;
				else 
					rBaudCnt <= conv_std_logic_vector(cBaudCnt, 10);
				end if;
			end if;
		end if;
	End Process u_rBaudCnt;
	
	u_rBaudEnd : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rBaudEnd <= '0';
			else
				if ( rBaudCnt=1 ) then
					rBaudEnd <= '1';
				else
					rBaudEnd <= '0';
				end if;
			end if;
		end if;
	End Process u_rBaudEnd;
	
	u_rSerData : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rSerData <= (others=>'1');
			else
				if ( rTxFfRdEn(1)='1' ) then
					rSerData(9) <= '1';
					rSerData(8 downto 1) <= TxFfRdData;
					rSerData(0) <= '0';
				elsif ( rBaudEnd='1' ) then
					rSerData <= '1' & rSerData(9 downto 1);
				else
					rSerData <= rSerData;
				end if;
			end if;
		end if;
	End Process u_rSerData;
	
	u_rState : Process (Clk) Is
	Begin
		if (rising_edge(Clk) ) then
			if ( RstB = '0' ) then
				rState <= stIdle;
			else
				case ( rState ) is
					when stIdle =>
						if ( TxFfEmpty='0' ) then
							rState <= stRdReq;
						else
							rState <= stIdle;
						end if;
					
					when stRdReq =>
						rState <= stWtData;
					
					when stWtData =>
						if ( rTxFfRdEn(1)='1' ) then
							rState <= stWtEnd;
						end if;
					
					when stWtEnd =>
						if ( rBaudEnd='1' ) and ( rDataCnt=9 ) then
							rState <= stIdle;
						else
							rState <= stWtEnd;
						end if;
					
				end case;
			end if;
		end if;
	End Process u_rState;
	
	u_rTxFfRdEn : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rTxFfRdEn <= "00";
			else
				rTxFfRdEn(1) <= rTxFfRdEn(0);
				if ( rState=stWtData ) then
					rTxFfRdEn(0) <= '1';
				else
					rTxFfRdEn(0) <= '0';
				end if;
			end if;
		end if;
	End Process u_rTxFfRdEn;
	
	u_rDataCnt : Process (Clk) Is
	Begin
		if ( rising_edge(Clk) ) then
			if ( RstB='0' ) then
				rDataCnt(3 downto 0) <= (others=>'0');
			else
				if ( rState=stWtEnd ) then
					if ( rBaudEnd='1' ) then
						rDataCnt(3 downto 0) <= rDataCnt(3 downto 0) + 1;
					else					
						rDataCnt(3 downto 0) <= rDataCnt(3 downto 0);
					end if;
				else
					rDataCnt(3 downto 0) <= (others=>'0');
				end if;
			end if;
		end if;
	End Process u_rDataCnt;
	
End Architecture rtl;