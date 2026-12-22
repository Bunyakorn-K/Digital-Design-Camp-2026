----------------------------------------------------------------------------------
-- Company: 
-- Engineer: Bunyakorn K.
-- 
-- Create Date: 12/21/2026 06:37:13 PM
-- Design Name: 
-- Module Name: TbUserDdr - Behavioral
-- Project Name: DDCamp
-- Target Devices: 
-- Tool Versions: 
-- Description: Self-checking testbench for UserWrDdr and UserRdDdr
-- 
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TbUserDdr is
--  Port ( );
end TbUserDdr;

architecture Behavioral of TbUserDdr is

----------------------------------------------------------------------------------
-- Constant Declaration
----------------------------------------------------------------------------------
	constant tClk			: time := 10 ns;		-- 100 MHz UserClk

----------------------------------------------------------------------------------
-- Component Declaration
----------------------------------------------------------------------------------
	component UserWrDdr is
		Port (
			RstB			: in	std_logic;
			Clk				: in	std_logic;
			MemInitDone		: in	std_logic;
			U2DCmdFfWrCnt	: in	std_logic_vector( 7 downto 0 );
			U2DCmdFfWrEn	: out	std_logic;
			U2DCmdFfWrData	: out	std_logic_vector( 21 downto 0 );
			U2DDataFfWrCnt	: in	std_logic_vector( 15 downto 0 );
			U2DDataFfWrEn	: out	std_logic;
			U2DDataFfWrData	: out	std_logic_vector( 31 downto 0 );
			T2UWrEn			: in	std_logic;
			T2UWrData		: in	std_logic_vector( 31 downto 0 );
			T2UWrCnt		: out	std_logic_vector( 15 downto 0 )
		);
	end component UserWrDdr;

	component UserRdDdr is
		Port (
			RstB			: in	std_logic;
			Clk				: in	std_logic;
			DipSwitch		: in	std_logic_vector( 1 downto 0 );
			HDMIEnable		: out	std_logic;
			MemInitDone		: in	std_logic;
			D2UCmdFfWrCnt	: in	std_logic_vector( 7 downto 0 );
			D2UCmdFfWrEn	: out	std_logic;
			D2UCmdFfWrData	: out	std_logic_vector( 21 downto 0 );
			D2UDataFfEmpty	: in	std_logic;
			D2UDataFfRdEn	: out	std_logic;
			D2UDataFfRdData	: in	std_logic_vector( 31 downto 0 );
			URd2HFfWrEn		: out	std_logic;
			URd2HFfWrData	: out	std_logic_vector( 31 downto 0 );
			URd2HFfWrCnt	: in	std_logic_vector( 15 downto 0 )
		);
	end component UserRdDdr;

----------------------------------------------------------------------------------
-- Signal Declaration
----------------------------------------------------------------------------------
	signal TM				: integer range 0 to 255 := 0;

	-- Common
	signal Clk				: std_logic := '1';
	signal RstB				: std_logic := '0';
	signal MemInitDone		: std_logic := '0';

	-- UserWrDdr signals
	signal U2DCmdFfWrCnt	: std_logic_vector( 7 downto 0 )  := (others => '0');
	signal U2DCmdFfWrEn		: std_logic;
	signal U2DCmdFfWrData	: std_logic_vector( 21 downto 0 );

	signal U2DDataFfWrCnt	: std_logic_vector( 15 downto 0 ) := (others => '0');
	signal U2DDataFfWrEn	: std_logic;
	signal U2DDataFfWrData	: std_logic_vector( 31 downto 0 );

	signal T2UWrEn			: std_logic := '0';
	signal T2UWrData		: std_logic_vector( 31 downto 0 ) := (others => '0');
	signal T2UWrCnt			: std_logic_vector( 15 downto 0 );

	-- UserRdDdr signals
	signal DipSwitch		: std_logic_vector( 1 downto 0 )  := "00";
	signal HDMIEnable		: std_logic;

	signal D2UCmdFfWrCnt	: std_logic_vector( 7 downto 0 )  := (others => '0');
	signal D2UCmdFfWrEn		: std_logic;
	signal D2UCmdFfWrData	: std_logic_vector( 21 downto 0 );

	signal D2UDataFfEmpty	: std_logic := '1';
	signal D2UDataFfRdEn	: std_logic;
	signal D2UDataFfRdData	: std_logic_vector( 31 downto 0 ) := (others => '0');

	signal URd2HFfWrEn		: std_logic;
	signal URd2HFfWrData	: std_logic_vector( 31 downto 0 );
	signal URd2HFfWrCnt		: std_logic_vector( 15 downto 0 ) := (others => '0');

	-- Monitor / Check flags
	signal rWrCmdSeen		: std_logic := '0';
	signal rWrCmdLastAddr	: std_logic_vector( 21 downto 0 ) := (others => '0');
	signal rWrDataCnt		: integer := 0;

	-- Standard FIFO behavioral model (1-clock Dout latency)
	signal rRdModelData		: std_logic_vector( 31 downto 0 ) := x"A0000000";

begin

----------------------------------------------------------------------------------
-- Clock & DUT Instantiation
----------------------------------------------------------------------------------
	u_Clk : process
	begin
		Clk <= '1';
		wait for tClk/2;
		Clk <= '0';
		wait for tClk/2;
	end process u_Clk;

	u_UserWrDdr : UserWrDdr
	port map (
		RstB			=> RstB,
		Clk				=> Clk,
		MemInitDone		=> MemInitDone,
		U2DCmdFfWrCnt	=> U2DCmdFfWrCnt,
		U2DCmdFfWrEn	=> U2DCmdFfWrEn,
		U2DCmdFfWrData	=> U2DCmdFfWrData,
		U2DDataFfWrCnt	=> U2DDataFfWrCnt,
		U2DDataFfWrEn	=> U2DDataFfWrEn,
		U2DDataFfWrData	=> U2DDataFfWrData,
		T2UWrEn			=> T2UWrEn,
		T2UWrData		=> T2UWrData,
		T2UWrCnt		=> T2UWrCnt
	);

	u_UserRdDdr : UserRdDdr
	port map (
		RstB			=> RstB,
		Clk				=> Clk,
		DipSwitch		=> DipSwitch,
		HDMIEnable		=> HDMIEnable,
		MemInitDone		=> MemInitDone,
		D2UCmdFfWrCnt	=> D2UCmdFfWrCnt,
		D2UCmdFfWrEn	=> D2UCmdFfWrEn,
		D2UCmdFfWrData	=> D2UCmdFfWrData,
		D2UDataFfEmpty	=> D2UDataFfEmpty,
		D2UDataFfRdEn	=> D2UDataFfRdEn,
		D2UDataFfRdData	=> D2UDataFfRdData,
		URd2HFfWrEn		=> URd2HFfWrEn,
		URd2HFfWrData	=> URd2HFfWrData,
		URd2HFfWrCnt	=> URd2HFfWrCnt
	);

----------------------------------------------------------------------------------
-- Monitor: Capture Write Command & Data Count
----------------------------------------------------------------------------------
	u_WrMon : process (Clk)
	begin
		if (rising_edge(Clk)) then
			if (RstB = '0') then
				rWrCmdSeen     <= '0';
				rWrCmdLastAddr <= (others => '0');
				rWrDataCnt     <= 0;
			else
				if (U2DDataFfWrEn = '1') then
					rWrDataCnt <= rWrDataCnt + 1;
				end if;

				if (U2DCmdFfWrEn = '1') then
					rWrCmdSeen     <= '1';
					rWrCmdLastAddr <= U2DCmdFfWrData;
				else
					rWrCmdSeen     <= '0';
				end if;
			end if;
		end if;
	end process u_WrMon;

----------------------------------------------------------------------------------
-- Standard FIFO Model for D2UDataFf (1-clock read latency)
----------------------------------------------------------------------------------
	u_RdFifoModel : process (Clk)
	begin
		if (rising_edge(Clk)) then
			if (RstB = '0') then
				D2UDataFfRdData <= (others => '0');
				rRdModelData    <= x"A0000000";
			else
				if (D2UDataFfRdEn = '1') then
					D2UDataFfRdData <= rRdModelData;
					rRdModelData    <= std_logic_vector(unsigned(rRdModelData) + 1);
				end if;
			end if;
		end if;
	end process u_RdFifoModel;

----------------------------------------------------------------------------------
-- Main Self-Checking Test Process
----------------------------------------------------------------------------------
	u_Test : process
		variable vRdExpected : std_logic_vector( 31 downto 0 );
	begin
		------------------------------------------------------------------
		-- TM=0 : Reset & Wait before MemInitDone (Nothing should fire)
		------------------------------------------------------------------
		TM <= 0; wait for 1 ns;
		Report "TM=" & integer'image(TM) & " : Reset & MemInitDone='0' check";

		RstB			<= '0';
		MemInitDone		<= '0';
		T2UWrEn			<= '1';			-- ลองส่งข้อมูลมาก่อน MemInitDone
		T2UWrData		<= x"DEADBEEF";
		U2DDataFfWrCnt	<= (others => '0');
		U2DCmdFfWrCnt	<= (others => '0');
		D2UCmdFfWrCnt	<= (others => '0');
		D2UDataFfEmpty	<= '1';
		URd2HFfWrCnt	<= (others => '0');
		DipSwitch		<= "00";

		wait for 5*tClk;
		RstB <= '1';
		wait for 5*tClk;

		assert (U2DDataFfWrEn = '0' and U2DCmdFfWrEn = '0')
			report "ERROR [TM=0] : UserWrDdr wrote before MemInitDone='1'!"
			severity failure;

		assert (D2UCmdFfWrEn = '0' and D2UDataFfRdEn = '0' and HDMIEnable = '0')
			report "ERROR [TM=0] : UserRdDdr became active before MemInitDone='1'!"
			severity failure;

		Report "PASS  [TM=0] : Both modules stay idle when MemInitDone='0'";

		------------------------------------------------------------------
		-- TM=1 : UserWrDdr Normal Burst (32 words = 1 burst -> Addr 0x000000)
		------------------------------------------------------------------
		TM <= 1; wait for 1 ns;
		Report "TM=" & integer'image(TM) & " : UserWrDdr normal 1-burst write";

		T2UWrEn     <= '0';
		MemInitDone <= '1';
		-- หยุดฝั่งอ่านชั่วคราวไม่ให้กวนตอนเทสเขียน
		D2UCmdFfWrCnt <= x"1F";
		wait until rising_edge(Clk);
		wait until rising_edge(Clk);

		-- ส่ง 32 words (0 ถึง 31)
		for i in 0 to 31 loop
			T2UWrEn   <= '1';
			T2UWrData <= std_logic_vector(to_unsigned(i, 32));
			wait until rising_edge(Clk);
			wait for 1 ns;

			assert (U2DDataFfWrEn = '1')
				report "ERROR [TM=1] Word=" & integer'image(i) & " : U2DDataFfWrEn should be '1'!"
				severity failure;

			if (i = 31) then
				assert (rWrCmdSeen = '1')
					report "ERROR [TM=1] : U2DCmdFfWrEn did NOT pulse at word 31!"
					severity failure;
				assert (rWrCmdLastAddr = "00" & x"00000")
					report "ERROR [TM=1] : Wrong write addr! Expected=0x000000 Got=0x" & to_hstring("00" & rWrCmdLastAddr)
					severity failure;
			end if;
		end loop;

		T2UWrEn <= '0';
		wait until rising_edge(Clk);
		Report "PASS  [TM=1] : Burst 0 (32 words) & Cmd Addr 0x000000 matched";

		------------------------------------------------------------------
		-- TM=2 : UserWrDdr Backpressure (U2DDataFfWrCnt = 224 mid-burst)
		------------------------------------------------------------------
		TM <= 2; wait for 1 ns;
		Report "TM=" & integer'image(TM) & " : UserWrDdr backpressure check";

		-- ส่งไปก่อน 10 words (0..9)
		for i in 0 to 9 loop
			T2UWrEn   <= '1';
			T2UWrData <= std_logic_vector(to_unsigned(100 + i, 32));
			wait until rising_edge(Clk);
		end loop;

		-- จำลอง FIFO ใกล้เต็ม (>= 224)
		U2DDataFfWrCnt <= x"00E0";	-- 224
		wait for 1 ns;
		assert (U2DDataFfWrEn = '0')
			report "ERROR [TM=2] : U2DDataFfWrEn did NOT stop when U2DDataFfWrCnt=224!"
			severity failure;
		assert (U2DCmdFfWrEn = '0')
			report "ERROR [TM=2] : U2DCmdFfWrEn pulsed while paused!"
			severity failure;

		wait for 3*tClk;

		-- ปลด Backpressure แล้วส่งอีก 22 words ที่เหลือ (10..31)
		U2DDataFfWrCnt <= x"00DF";	-- 223
		for i in 10 to 31 loop
			T2UWrEn   <= '1';
			T2UWrData <= std_logic_vector(to_unsigned(100 + i, 32));
			wait until rising_edge(Clk);
			wait for 1 ns;

			if (i = 31) then
				assert (rWrCmdSeen = '1')
					report "ERROR [TM=2] : U2DCmdFfWrEn did NOT pulse after resuming to word 31!"
					severity failure;
				assert (rWrCmdLastAddr = "00" & x"00001")
					report "ERROR [TM=2] : Wrong write addr! Expected=0x000001 Got=0x" & to_hstring("00" & rWrCmdLastAddr)
					severity failure;
			end if;
		end loop;

		T2UWrEn <= '0';
		wait until rising_edge(Clk);
		Report "PASS  [TM=2] : Backpressure held rWordCnt & emitted Addr 0x000001 correctly";

		------------------------------------------------------------------
		-- TM=3 : UserRdDdr Command, DipSwitch & 1-clk FIFO Latency
		------------------------------------------------------------------
		TM <= 3; wait for 1 ns;
		Report "TM=" & integer'image(TM) & " : UserRdDdr cmd & 1-clk Std FIFO latency";

		assert (HDMIEnable = '1')
			report "ERROR [TM=3] : HDMIEnable should be '1' after MemInitDone!"
			severity failure;

		-- ปล่อยให้ UserRdDdr ยิง Read Command (DipSwitch="00" -> Addr 0x000000)
		DipSwitch     <= "00";
		D2UCmdFfWrCnt <= x"00";
		wait for 1 ns;
		assert (D2UCmdFfWrEn = '1')
			report "ERROR [TM=3] : D2UCmdFfWrEn should be '1' when CmdFf has space!"
			severity failure;
		assert (D2UCmdFfWrData(21 downto 20) = "00")
			report "ERROR [TM=3] : Top 2 bits of D2UCmdFfWrData do not match DipSwitch='00'!"
			severity failure;

		-- เปลี่ยน DipSwitch เป็น "10" (Image #3)
		wait until rising_edge(Clk);
		DipSwitch <= "10";
		wait for 1 ns;
		assert (D2UCmdFfWrData(21 downto 20) = "10")
			report "ERROR [TM=3] : Top 2 bits of D2UCmdFfWrData do not match DipSwitch='10'!"
			severity failure;

		-- เช็ก 1-clock latency ของ Standard FIFO (D2UDataFfRdEn -> URd2HFfWrEn)
		D2UDataFfEmpty <= '0';
		URd2HFfWrCnt   <= x"0010";
		wait for 1 ns;
		assert (D2UDataFfRdEn = '1')
			report "ERROR [TM=3] : D2UDataFfRdEn should be '1'!"
			severity failure;
		assert (URd2HFfWrEn = '0')
			report "ERROR [TM=3] : URd2HFfWrEn asserted TOO EARLY (no 1-clk delay)!"
			severity failure;

		wait until rising_edge(Clk);
		wait for 1 ns;
		vRdExpected := x"A0000000";
		assert (URd2HFfWrEn = '1')
			report "ERROR [TM=3] : URd2HFfWrEn did NOT assert 1 clk after D2UDataFfRdEn!"
			severity failure;
		assert (URd2HFfWrData = vRdExpected)
			report "ERROR [TM=3] : Read data mismatch! Expected=0x" & to_hstring(vRdExpected) &
			       " Got=0x" & to_hstring(URd2HFfWrData)
			severity failure;

		Report "PASS  [TM=3] : Read Cmd, DipSwitch, and 1-clk FIFO latency matched";

		------------------------------------------------------------------
		-- TM=4 : UserRdDdr Backpressure (URd2HFfWrCnt >= 496 -> x"FFF0")
		------------------------------------------------------------------
		TM <= 4; wait for 1 ns;
		Report "TM=" & integer'image(TM) & " : UserRdDdr HDMI FIFO backpressure";

		URd2HFfWrCnt <= x"FFF0";	-- บิต 15..4 เป็น '1' หมด (>= 496 of 512)
		wait for 1 ns;
		assert (D2UDataFfRdEn = '0')
			report "ERROR [TM=4] : D2UDataFfRdEn did NOT stop when URd2HFfWrCnt=0xFFF0!"
			severity failure;

		-- URd2HFfWrEn ต้องตกเป็น '0' ใน clock ถัดไป
		wait until rising_edge(Clk);
		wait for 1 ns;
		assert (URd2HFfWrEn = '0')
			report "ERROR [TM=4] : URd2HFfWrEn did NOT drop 1 clk after D2UDataFfRdEn!"
			severity failure;

		Report "PASS  [TM=4] : UserRdDdr backpressure stopped cleanly";

		------------------------------------------------------------------
		-- Done
		------------------------------------------------------------------
		TM <= 255; wait for 1 ns;
		wait for 5*tClk;
		Report "##### ALL TESTS PASSED - End Simulation #####" Severity Failure;
		wait;

	end process u_Test;

end Behavioral;
