-------------------------------------------------------------------------------------------------------
-- Copyright (c) 2017, Design Gateway Co., Ltd.
-- All rights reserved.
--
-- Redistribution and use in source and binary forms, with or without modification,
-- are permitted provided that the following conditions are met:
-- 1. Redistributions of source code must retain the above copyright notice,
-- this list of conditions and the following disclaimer.
--
-- 2. Redistributions in binary form must reproduce the above copyright notice,
-- this list of conditions and the following disclaimer in the documentation
-- and/or other materials provided with the distribution.
--
-- 3. Neither the name of the copyright holder nor the names of its contributors
-- may be used to endorse or promote products derived from this software
-- without specific prior written permission.
--
-- THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
-- ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO,
-- THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED.
-- IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT,
-- INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
-- PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
-- HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
-- OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE,
-- EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
-------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------
-- Filename     MtDdr.vhd
-- Title        AXI4-Master DDR Controller Top Module
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      1.00
-- Author       C.Parinthorn
-- Date         2026/07/31
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.ALL;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

Entity MtDdr Is
	Port 
	( 
		RstB   			    	: in	std_logic;							-- PL Key 1 (active low)
		Clk			        	: out 	std_logic;							-- PS clock 150 MHz
		
		-- PS
		DDR_addr 				: inout std_logic_vector( 14 downto 0 );
		DDR_ba 					: inout std_logic_vector(  2 downto 0 );
		DDR_cas_n 				: inout std_logic;
		DDR_ck_n 				: inout std_logic;
		DDR_ck_p 				: inout std_logic;
		DDR_cke 				: inout std_logic;
		DDR_cs_n 				: inout std_logic;
		DDR_dm 					: inout std_logic_vector(  3 downto 0 );
		DDR_dq 					: inout std_logic_vector( 31 downto 0 );
		DDR_dqs_n 				: inout std_logic_vector(  3 downto 0 );
		DDR_dqs_p 				: inout std_logic_vector(  3 downto 0 );
		DDR_odt 				: inout std_logic;
		DDR_ras_n 				: inout std_logic;
		DDR_reset_n 			: inout std_logic;
		DDR_we_n 				: inout std_logic;
		
		FIXED_IO_ddr_vrn 		: inout std_logic;
		FIXED_IO_ddr_vrp 		: inout std_logic;
		FIXED_IO_mio 			: inout std_logic_vector( 53 downto 0 );
		FIXED_IO_ps_clk 		: inout std_logic;
		FIXED_IO_ps_porb 		: inout std_logic;
		FIXED_IO_ps_srstb 		: inout std_logic;
		
		-- Memory Init
		MemInitDone				: out 	std_logic;
		
		-- MtDdrWr
		MtDdrWrReq				: in 	std_logic;
		MtDdrWrBusy				: out 	std_logic;
		MtDdrWrAddr				: in 	std_logic_vector( 28 downto 7 );
		
		-- T2UWrFf
		WrFfRdEn				: out 	std_logic;
		WrFfRdData				: in 	std_logic_vector( 63 downto 0 );
		WrFfRdCnt				: in 	std_logic_vector( 15 downto 0 );
		
		-- MtDdrRd
		MtDdrRdReq				: in 	std_logic;
		MtDdrRdBusy				: out 	std_logic;
		MtDdrRdAddr				: in 	std_logic_vector( 28 downto 7 );
		
		-- UWr2DFf
		RdFfWrEn				: out 	std_logic;
		RdFfWrData				: out 	std_logic_vector( 63 downto 0 );
		RdFfWrCnt				: in 	std_logic_vector( 15 downto 0 )
	);
End Entity MtDdr;

Architecture rtl of MtDdr Is

----------------------------------------------------------------------------------
-- Component declaration
----------------------------------------------------------------------------------
	
	-- Processor I/O
	Component design_1_wrapper Is
	Port 
	(
		DDR_addr 				: inout std_logic_vector( 14 downto 0 );
		DDR_ba 					: inout std_logic_vector(  2 downto 0 );
		DDR_cas_n		 		: inout std_logic;
		DDR_ck_n 				: inout std_logic;
		DDR_ck_p 				: inout std_logic;
		DDR_cke 				: inout std_logic;
		DDR_cs_n 				: inout std_logic;
		DDR_dm 					: inout std_logic_vector(  3 downto 0 );
		DDR_dq 					: inout std_logic_vector( 31 downto 0 );
		DDR_dqs_n 				: inout std_logic_vector(  3 downto 0 );
		DDR_dqs_p 				: inout std_logic_vector(  3 downto 0 );
		DDR_odt 				: inout std_logic;
		DDR_ras_n 				: inout std_logic;
		DDR_reset_n 			: inout std_logic;
		DDR_we_n 				: inout std_logic;
		
		FIXED_IO_ddr_vrn 		: inout std_logic;
		FIXED_IO_ddr_vrp 		: inout std_logic;
		FIXED_IO_mio 			: inout std_logic_vector( 53 downto 0 );
		FIXED_IO_ps_clk 		: inout std_logic;
		FIXED_IO_ps_porb 		: inout std_logic;
		FIXED_IO_ps_srstb 		: inout std_logic;
		
		-- AXI4 Read Address 
		S00_AXI_0_araddr 		: in 	std_logic_vector( 31 downto 0 );
		S00_AXI_0_arburst 		: in 	std_logic_vector(  1 downto 0 );
		S00_AXI_0_arcache 		: in 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_arid 			: in 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_arlen 		: in 	std_logic_vector(  7 downto 0 );
		S00_AXI_0_arlock 		: in 	std_logic_vector(  0 	 to 0 );
		S00_AXI_0_arprot 		: in 	std_logic_vector(  2 downto 0 );
		S00_AXI_0_arqos 		: in 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_arready 		: out 	std_logic;
		S00_AXI_0_arregion 		: in 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_arsize 		: in 	std_logic_vector(  2 downto 0 );
		S00_AXI_0_arvalid 		: in 	std_logic;
		
		-- AXI4 Write Address
		S00_AXI_0_awaddr 		: in 	std_logic_vector( 31 downto 0 );
		S00_AXI_0_awburst 		: in 	std_logic_vector(  1 downto 0 );
		S00_AXI_0_awcache 		: in 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_awid 			: in	std_logic_vector(  3 downto 0 );
		S00_AXI_0_awlen 		: in 	std_logic_vector(  7 downto 0 );
		S00_AXI_0_awlock 		: in 	std_logic_vector(  0 	 to 0 );
		S00_AXI_0_awprot 		: in 	std_logic_vector(  2 downto 0 );
		S00_AXI_0_awqos 		: in 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_awready 		: out	std_logic;
		S00_AXI_0_awregion 		: in 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_awsize 		: in 	std_logic_vector(  2 downto 0 );
		S00_AXI_0_awvalid 		: in 	std_logic;
		
		-- AXI4 Write Response
		S00_AXI_0_bid 			: out 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_bready 		: in 	std_logic;
		S00_AXI_0_bresp 		: out 	std_logic_vector(  1 downto 0 );
		S00_AXI_0_bvalid 		: out 	std_logic;
		
		-- AXI4 Read Data
		S00_AXI_0_rdata 		: out 	std_logic_vector( 63 downto 0 );
		S00_AXI_0_rid 			: out 	std_logic_vector(  3 downto 0 );
		S00_AXI_0_rlast 		: out 	std_logic;
		S00_AXI_0_rready 		: in 	std_logic;
		S00_AXI_0_rresp 		: out 	std_logic_vector(  1 downto 0 );
		S00_AXI_0_rvalid 		: out 	std_logic;
		
		-- AXI4 Write Data
		S00_AXI_0_wdata 		: in 	std_logic_vector( 63 downto 0 );
		S00_AXI_0_wlast 		: in 	std_logic;
		S00_AXI_0_wready 		: out 	std_logic;
		S00_AXI_0_wstrb 		: in	std_logic_vector(  7 downto 0 );
		S00_AXI_0_wvalid 		: in 	std_logic;
		
		FCLK_CLK0      			: out 	std_logic;							-- PS clock 150 MHz
		axi_hp_clk 				: in 	std_logic;							-- PS clock
		axim_rst_n 				: out 	std_logic_vector(  0 	  to 0 )	-- Processor reset (active low) 
	);
	End Component design_1_wrapper;
	
	Component MtDdrWr Is
    Port
	(
		RstB					: in	std_logic;							-- Reset (Active low)
		Clk						: in	std_logic;							-- PS clock 150 MHz
		
		-- Command UserWrDdr I/F
		MtDdrWrReq				: in	std_logic;
		MtDdrWrBusy				: out	std_logic;
		MtDdrWrAddr				: in	std_logic_vector( 28 downto 7 );
		
		-- T2UWrFf
		WrFfRdEn				: out	std_logic;
		WrFfRdData				: in	std_logic_vector( 63 downto 0 );
		WrFfRdCnt				: in	std_logic_vector( 15 downto 0 );
		
		-- Master AXI4 Write Address
		MtAwId					: out	std_logic_vector(  3 downto 0 );
		MtAwAddr				: out 	std_logic_vector( 28 downto 0 );
		MtAwLen					: out	std_logic_vector(  7 downto 0 );
		MtAwSize				: out	std_logic_vector(  2 downto 0 );
		MtAwBurst				: out	std_logic_vector(  1 downto 0 );
		MtAwLock				: out	std_logic_vector(  0 downto 0 );
		MtAwValid				: out	std_logic;
		MtAwReady				: in	std_logic;
		
		-- Master AXI4 Write Data
		MtWData					: out 	std_logic_vector( 63 downto 0 );
		MtWStrb					: out 	std_logic_vector(  7 downto 0 );
		MtWLast					: out	std_logic;
		MtWValid				: out	std_logic;
		MtWReady				: in	std_logic;
		
		-- Master AXI4 Write Response
		MtBId					: in 	std_logic_vector(  3 downto 0 );
		MtBResp					: in 	std_logic_vector(  1 downto 0 );
		MtBValid				: in	std_logic;
		MtBReady				: out	std_logic
	);
	End Component MtDdrWr;
	
	Component MtDdrRd Is
    Port 
	(	
		RstB					: in	std_logic;							-- Reset (Active low)
		Clk						: in	std_logic;							-- PS clock 150 MHz

		-- Command UserRdDdr I/F
		MtDdrRdReq				: in	std_logic;
		MtDdrRdBusy				: out	std_logic;
		MtDdrRdAddr				: in	std_logic_vector( 28 downto 7 );
		
		-- UWr2DFf
		RdFfWrEn				: out	std_logic;
		RdFfWrData				: out	std_logic_vector( 63 downto 0 );
		RdFfWrCnt				: in	std_logic_vector( 15 downto 0 );
		
		-- AXI4 Read Address
		MtArId					: out	std_logic_vector(  3 downto 0 );
		MtArAddr				: out	std_logic_vector( 28 downto 0 );
		MtArLen					: out	std_logic_vector(  7 downto 0 );
		MtArSize				: out 	std_logic_vector(  2 downto 0 );
		MtArBurst				: out 	std_logic_vector(  1 downto 0 );
		MtArLock				: out 	std_logic_vector(  0 downto 0 );
		MtArValid				: out 	std_logic;
		MtArReady				: in 	std_logic;
		
		-- AXI4 Read data
		MtRId					: in	std_logic_vector(  3 downto 0 );
		MtRData					: in 	std_logic_vector( 63 downto 0 );
		MtRResp					: in	std_logic_vector(  1 downto 0 );
		MtRLast					: in 	std_logic;
		MtRValid				: in 	std_logic;
		MtRReady				: out 	std_logic
	);		
	End Component MtDdrRd;
	
----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------
	
	-- Processor reset
	signal  axim_rst_n			: std_logic_vector(  0 downto 0 );
	signal  rst_n           	: std_logic;
	
	-- PS clock 150 MHz
	signal  M_AXI_ACLK      	: std_logic;								
	
	-- AXI4 Write Address
	signal	MtAwId				: std_logic_vector(  3 downto 0 );			-- Write ID 
	signal	MtAwAddr			: std_logic_vector( 28 downto 0 );			-- Write Address 
	signal	MtAwLen				: std_logic_vector(  7 downto 0 );			-- Write Length (Number of transfer per burst)
	signal	MtAwSize			: std_logic_vector(  2 downto 0 );			-- Write Size (Size of data in bytes per transfer)
	signal	MtAwBurst			: std_logic_vector(  1 downto 0 );			-- Write Burst type
	signal	MtAwLock			: std_logic_vector(  0 downto 0 );			-- Write Access type 
	signal	MtAwValid			: std_logic;								-- Write Address valid (from Master)
	signal	MtAwReady			: std_logic;								-- Write Address ready (from Slave)
	signal  S00_AXI_0_awaddr	: std_logic_vector( 31 downto 0 );			-- Write Address offset x2000_0000
	
	-- AXI4 Write Data
	signal 	MtWData				: std_logic_vector( 63 downto 0 );			-- Write Data
	signal 	MtWStrb				: std_logic_vector(  7 downto 0 );			-- Write Byte enable
	signal 	MtWLast				: std_logic;								-- Write Last Data
	signal 	MtWValid			: std_logic;								-- Write Data valid (from Master)
	signal 	MtWReady			: std_logic;								-- Write Address
	
	-- AXI4 Write Response
	signal 	MtBId				: std_logic_vector(  3 downto 0 );			-- Write ID
	signal 	MtBResp				: std_logic_vector(  1 downto 0 );			-- Write Response
	signal 	MtBValid			: std_logic;								-- Write Response valid (from Slave)
	signal 	MtBReady			: std_logic;								-- Write Response ready (from Master)
	
	-- AXI4 Read Address
	signal 	MtArId				: std_logic_vector(  3 downto 0 );			-- Read ID
	signal 	MtArAddr			: std_logic_vector( 28 downto 0 );			-- Read Address
	signal 	MtArLen				: std_logic_vector(  7 downto 0 );			-- Read Length
	signal 	MtArSize			: std_logic_vector(  2 downto 0 );			-- Read Size
	signal 	MtArBurst			: std_logic_vector(  1 downto 0 );			-- Read Burst Type
	signal 	MtArLock			: std_logic_vector(  0 downto 0 );			-- Read Access type
	signal 	MtArValid			: std_logic;								-- Read Address Valid (from Master)
	signal 	MtArReady			: std_logic;								-- Read Address Ready (from Slave)
	signal  S00_AXI_0_araddr	: std_logic_vector( 31 downto 0 );			-- Read Address x2000_0000
	
	-- AXI4 Read Data
	signal 	MtRId				: std_logic_vector(  3 downto 0 );			-- Read ID
	signal 	MtRData				: std_logic_vector( 63 downto 0 );			-- Read Data
	signal 	MtRResp				: std_logic_vector(  1 downto 0 );			-- Read Response
	signal 	MtRLast				: std_logic;								-- Read Last Data
	signal 	MtRValid			: std_logic;								-- Read Valid (from Slave)
	signal 	MtRReady			: std_logic;								-- Read Ready (from Master)
	
	-- Mem Init
	signal	rInitCnt			: std_logic_vector( 22 downto 0 );			-- Initial counter
	signal 	rMemInitDone		: std_logic;								-- Initial done

begin

----------------------------------------------------------------------------------
-- Internal Assignment 
----------------------------------------------------------------------------------
	
	-- Read and Write start at 0x2000_0000
	S00_AXI_0_araddr(31 downto 0) 		<= "001" & MtArAddr(28 downto 0);	
    S00_AXI_0_awaddr(31 downto 0) 		<= "001" & MtAwAddr(28 downto 0);	
	
----------------------------------------------------------------------------------
-- Output Assignment 
----------------------------------------------------------------------------------
	
	-- PS clock 150 MHz
    Clk         	<= M_AXI_ACLK;
    
	-- Memory Init
	MemInitDone		<= rMemInitDone;
	
----------------------------------------------------------------------------------
-- DFF 
----------------------------------------------------------------------------------

	-----------------------------------------------------
	-- Mem Init delay
	
	-- Start counting after a reset
	u_rInitCnt	: Process (M_AXI_ACLK) Is
	begin
		if ( rising_edge(M_AXI_ACLK) ) then
			if ( RstB='0' ) then
				rInitCnt	<= ( others=>'0' );
			else
				if ( rInitCnt(22)='1' ) then
					rInitCnt	<= rInitCnt;
				else
					rInitCnt	<= rInitCnt + 1;
				end if;
			end if;
		end if;
	End Process u_rInitCnt;
	
	-- DFF of rInitCnt(22)
	u_rMemInitDone : Process (M_AXI_ACLK) Is
	begin
		if ( rising_edge(M_AXI_ACLK) ) then
			if ( RstB='0' ) then
				rMemInitDone	<= '0';
			else
				rMemInitDone	<= rInitCnt(22);
			end if;
		end if;
	End Process u_rMemInitDone;

	-----------------------------------------------------
	-- Component Mapping
	
	-- PS wrapper
	u_design_1_wrapper : design_1_wrapper
	Port Map
	(
		DDR_addr 			=> DDR_addr				,
		DDR_ba 				=> DDR_ba				,
		DDR_cas_n 			=> DDR_cas_n			,
		DDR_ck_n 			=> DDR_ck_n				,
		DDR_ck_p 			=> DDR_ck_p				,
		DDR_cke 			=> DDR_cke				,
		DDR_cs_n 			=> DDR_cs_n				,
		DDR_dm 				=> DDR_dm				,
		DDR_dq 				=> DDR_dq				,
		DDR_dqs_n 			=> DDR_dqs_n			,
		DDR_dqs_p 			=> DDR_dqs_p			,
		DDR_odt 			=> DDR_odt				,
		DDR_ras_n 			=> DDR_ras_n			,
		DDR_reset_n 		=> DDR_reset_n			,
		DDR_we_n 			=> DDR_we_n				,
		
		FIXED_IO_ddr_vrn 	=> FIXED_IO_ddr_vrn		,
		FIXED_IO_ddr_vrp 	=> FIXED_IO_ddr_vrp		,
		FIXED_IO_mio 		=> FIXED_IO_mio			,
		FIXED_IO_ps_clk 	=> FIXED_IO_ps_clk		,
		FIXED_IO_ps_porb 	=> FIXED_IO_ps_porb		,
		FIXED_IO_ps_srstb 	=> FIXED_IO_ps_srstb	,
		
		S00_AXI_0_araddr 	=> S00_AXI_0_araddr		,
		S00_AXI_0_arburst 	=> MtArBurst			,
		S00_AXI_0_arcache 	=> "0011"				,
		S00_AXI_0_arid 		=> MtArId				,
		S00_AXI_0_arlen 	=> MtArLen				,
		S00_AXI_0_arlock 	=> MtArLock(0 downto 0)	,
		S00_AXI_0_arprot 	=> "000"				,
		S00_AXI_0_arqos 	=> "0000"				,
		S00_AXI_0_arready 	=> MtArReady			,
		S00_AXI_0_arregion 	=> "0000"				,
		S00_AXI_0_arsize 	=> MtArSize				,
		S00_AXI_0_arvalid 	=> MtArValid			,
		
		S00_AXI_0_awaddr 	=> S00_AXI_0_awaddr		,
		S00_AXI_0_awburst 	=> MtAwBurst			,
		S00_AXI_0_awcache 	=> "0011"				,
		S00_AXI_0_awid 		=> MtAwId				,
		S00_AXI_0_awlen 	=> MtAwLen				,
		S00_AXI_0_awlock 	=> MtAwLock(0 downto 0)	,
		S00_AXI_0_awprot 	=> "000"				,
		S00_AXI_0_awqos 	=> "0000"				,
		S00_AXI_0_awready 	=> MtAwReady			,
		S00_AXI_0_awregion 	=> "0000"				,
		S00_AXI_0_awsize 	=> MtAwSize				,
		S00_AXI_0_awvalid 	=> MtAwValid			,
		
		S00_AXI_0_bid 		=> MtBId				,
		S00_AXI_0_bready 	=> MtBReady				,
		S00_AXI_0_bresp 	=> MtBResp				,
		S00_AXI_0_bvalid 	=> MtBValid				,
		
		S00_AXI_0_rdata 	=> MtRData				,
		S00_AXI_0_rid 		=> MtRId				,
		S00_AXI_0_rlast 	=> MtRLast				,
		S00_AXI_0_rready 	=> MtRReady				,
		S00_AXI_0_rresp 	=> MtRResp				,
		S00_AXI_0_rvalid 	=> MtRValid				,
		
		S00_AXI_0_wdata 	=> MtWData				,
		S00_AXI_0_wlast 	=> MtWLast				,
		S00_AXI_0_wready 	=> MtWReady				,
		S00_AXI_0_wstrb 	=> MtWStrb				,
		S00_AXI_0_wvalid 	=> MtWValid				,
		
		axi_hp_clk 			=> M_AXI_ACLK			,
		axim_rst_n 			=> axim_rst_n			,
		FCLK_CLK0 		    => M_AXI_ACLK
	);
	
	-- Master Write DDR
	u_MtDdrWr : MtDdrWr
    Port map
	(
		RstB				=> RstB					,
		Clk					=> M_AXI_ACLK			,
		
		MtDdrWrReq			=> MtDdrWrReq			,
		MtDdrWrBusy			=> MtDdrWrBusy			,
		MtDdrWrAddr			=> MtDdrWrAddr			,
		
		WrFfRdEn			=> WrFfRdEn				,
		WrFfRdData			=> WrFfRdData			,
		WrFfRdCnt			=> WrFfRdCnt			,
		
		MtAwId				=> MtAwId				,
		MtAwAddr			=> MtAwAddr				,
		MtAwLen				=> MtAwLen				,
		MtAwSize			=> MtAwSize				,
		MtAwBurst			=> MtAwBurst			,
		MtAwLock			=> MtAwLock				,
		MtAwValid			=> MtAwValid			,
		MtAwReady			=> MtAwReady			,
		
		MtWData				=> MtWData				,
		MtWStrb				=> MtWStrb				,
		MtWLast				=> MtWLast				,
		MtWValid			=> MtWValid				,
		MtWReady			=> MtWReady				,
		
		MtBId				=> MtBId				,
		MtBResp				=> MtBResp				,
		MtBValid			=> MtBValid				,
		MtBReady			=> MtBReady				
	);
	
	-- Master Read DDR
	u_MtDdrRd : MtDdrRd 
    Port map
	(	
		RstB				=> RstB					,
		Clk					=> M_AXI_ACLK			,

		MtDdrRdReq			=> MtDdrRdReq			,
		MtDdrRdBusy			=> MtDdrRdBusy			,
		MtDdrRdAddr			=> MtDdrRdAddr			,
		
		RdFfWrEn			=> RdFfWrEn				,
		RdFfWrData			=> RdFfWrData			,
		RdFfWrCnt			=> RdFfWrCnt			,
		
		MtArId				=> MtArId				,
		MtArAddr			=> MtArAddr				,
		MtArLen				=> MtArLen				,
		MtArSize			=> MtArSize				,
		MtArBurst			=> MtArBurst			,
		MtArLock			=> MtArLock				,
		MtArValid			=> MtArValid			,
		MtArReady			=> MtArReady			,
		
		MtRId				=> MtRId				,
		MtRData				=> MtRData				,
		MtRResp				=> MtRResp				,
		MtRLast				=> MtRLast				,
		MtRValid			=> MtRValid				,
		MtRReady			=> MtRReady				
	);	
	
End Architecture rtl;
