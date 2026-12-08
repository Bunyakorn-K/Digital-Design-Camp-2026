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
-- Filename     DataConv.vhd
-- Title        Convert 32-bit to RGB
--
-- Company      Design Gateway Co., Ltd.
-- Project      DDCamp
-- PJ No.       
-- Syntax       VHDL
-- Note         

-- Version      1.00
-- Author       C.Parinthorn
-- Date         2026/05/31
-- Remark       New Creation
----------------------------------------------------------------------------------
----------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.ALL;
use IEEE.std_logic_ARITH.all;
use IEEE.std_logic_UNSIGNED.all;

Entity DataConv Is
	Port 
	( 
		rst_n				: in 	std_logic;							-- active low reset
		clk					: in 	std_logic;							-- video clock 65 MHz
		
		-- UWr2DFf
		RdFfRdEn			: out 	std_logic;
		RdFfEmpty			: in 	std_logic;
		RdFfRdData			: in	std_logic_vector( 31 downto 0 );
		
		-- HDMI
		hs					: out	std_logic;							-- Horizontal Sync
		vs					: out	std_logic;							-- Vertical Sync
		de					: out	std_logic;							-- Data Enable
		rgb_r				: out 	std_logic_vector(  7 downto 0 );
		rgb_g				: out 	std_logic_vector(  7 downto 0 );
		rgb_b				: out 	std_logic_vector(  7 downto 0 )
	);
End Entity DataConv;

Architecture rtl of DataConv Is
----------------------------------------------------------------------------------
-- Component declaration
----------------------------------------------------------------------------------

	-- 1024 x 768 resolution 
    constant	CONST_H_ACTIVE	: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(1024   , 16)   ;	-- horizontal active time (pixels)
	constant	CONST_H_FP 		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(24		, 16)   ;	-- horizontal front porch (pixels)
	constant	CONST_H_SYNC	: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(136    , 16)   ;	-- horizontal sync time(pixels)
	constant	CONST_H_BP		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(160	, 16)   ;	-- horizontal back porch (pixels)
	constant	CONST_V_ACTIVE	: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(768	, 16)   ;	-- vertical active Time (lines)
	constant	CONST_V_FP		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(3	    , 16)   ;	-- vertical front porch (lines)
	constant	CONST_V_SYNC	: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(6	    , 16)   ;	-- vertical sync time (lines)
	constant	CONST_V_BP		: std_logic_vector( 15 downto 0 )	:= conv_std_logic_vector(29	    , 16)   ;	-- vertical back porch (lines)
	constant	CONST_HS_POL	: std_logic                         := conv_std_logic_vector(0	    ,  1)(0);	-- horizontal sync polarity, 1 : POSITIVE,0 : NEGATIVE;
	constant	CONST_VS_POL	: std_logic                         := conv_std_logic_vector(0	    ,  1)(0);	-- vertical sync polarity, 1 : POSITIVE,0 : NEGATIVE;

    constant	CONST_H_TOTAL   : std_logic_vector( 15 downto 0 )   := CONST_H_ACTIVE + CONST_H_FP + CONST_H_SYNC + CONST_H_BP;  -- horizontal total time (pixels)
    constant	CONST_V_TOTAL   : std_logic_vector( 15 downto 0 )   := CONST_V_ACTIVE + CONST_V_FP + CONST_V_SYNC + CONST_V_BP;  -- vertical total time (lines)

----------------------------------------------------------------------------------
-- Signal declaration
----------------------------------------------------------------------------------
	
	-- HDMI
	signal	hs_reg  	    : std_logic;                        -- horizontal sync register
	signal	vs_reg          : std_logic;                        -- vertical sync register
	signal	hs_reg_d0       : std_logic;  						-- delay 1 clock of 'hs_reg'
	signal	vs_reg_d0		: std_logic;  						-- delay 1 and 2 clock of 'vs_reg'
    signal	h_cnt        	: std_logic_vector( 11 downto 0 );  -- horizontal counter
    signal	v_cnt        	: std_logic_vector( 11 downto 0 );  -- vertical counter
    signal	active_x       	: std_logic_vector( 11 downto 0 );  -- video x position 
    signal	active_y       	: std_logic_vector( 11 downto 0 );  -- video y position 
    signal	rgb_r_reg     	: std_logic_vector(  7 downto 0 );  -- video red data register
    signal	rgb_g_reg     	: std_logic_vector(  7 downto 0 );  -- video green data register
    signal	rgb_b_reg     	: std_logic_vector(  7 downto 0 );  -- video blue data register
    signal	h_active        : std_logic;                        -- horizontal video active
    signal	v_active        : std_logic;                        -- vertical video active
    signal	video_active    : std_logic;                        -- video active(horizontal active and vertical active)
    signal	video_active_d0	: std_logic;  						-- delay 1 clock of 'video_active'

begin

----------------------------------------------------------------------------------
-- Internal assignment
----------------------------------------------------------------------------------

    video_active            <= h_active and v_active and ( not RdFfEmpty );

----------------------------------------------------------------------------------
-- Output assignment
----------------------------------------------------------------------------------
	
	-- RGB
    hs                      <= hs_reg_d0;
    vs                      <= vs_reg_d0;
    de                      <= video_active_d0;
    rgb_b                   <= RdFfRdData( 	7 downto 0 );
    rgb_g                   <= RdFfRdData( 15 downto 8 );
    rgb_r                   <= RdFfRdData( 23 downto 16 );
	
	-- UWr2DFf
	RdFfRdEn				<= video_active;	
	
----------------------------------------------------------------------------------
-- DFF 
----------------------------------------------------------------------------------

    -- Delay 1 clock of 'hs_reg', 'vs_reg' and 'video_active'
	u_delay : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				hs_reg_d0       <= '0';
                vs_reg_d0       <= '0';
                video_active_d0 <= '0';
				
			else
				hs_reg_d0       <= hs_reg;
                vs_reg_d0       <= vs_reg;
                video_active_d0 <= video_active;
			end if;
		end if;
	End Process u_delay;

-----------------------------------------------------
-- HSync

    -- Horizontal Counter
	u_h_cnt : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				h_cnt <= (others=>'0');
			else
				if ( h_cnt = (CONST_H_TOTAL - 1) ) then  -- horizontal counter maximum value
					h_cnt <= (others=>'0');
				else
					h_cnt <= h_cnt + 1;
				end if;
			end if;
		end if;
	End Process u_h_cnt;

    -- Horizontal Sync Register
	u_hs_reg : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				hs_reg <= '0';
			else
				if ( h_cnt = (CONST_H_FP - 1) ) then  -- horizontal sync begin
					hs_reg <= CONST_HS_POL;
                elsif ( h_cnt = (CONST_H_FP + CONST_H_SYNC - 1) ) then  -- horizontal sync end
					hs_reg <= not hs_reg;
				else
					hs_reg <= hs_reg;
				end if;
			end if;
		end if;
	End Process u_hs_reg;

    -- Horizontal Video Active
	u_h_active : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				h_active <= '0';
			else
				if ( h_cnt = (CONST_H_FP + CONST_H_SYNC + CONST_H_BP - 1) ) then  -- horizontal active begin
					h_active <= '1';
                elsif ( h_cnt = (CONST_H_TOTAL- 1) ) then  -- horizontal active end
					h_active <= '0';
				else
					h_active <= h_active;
				end if;
			end if;
		end if;
	End Process u_h_active;

    -- Video X Position
	u_active_x : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				active_x <= (others=>'0');
			else
				if ( h_cnt >= CONST_H_FP + CONST_H_SYNC + CONST_H_BP - 1 ) then  -- horizontal video active
					active_x <= h_cnt - (CONST_H_FP(11 downto 0) + CONST_H_SYNC(11 downto 0) + CONST_H_BP(11 downto 0) - 1);
				else
					active_x <= active_x;
				end if;
			end if;
		end if;
	End Process u_active_x;

-----------------------------------------------------
-- VSync

    -- Vertical Counter
	u_v_cnt : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				v_cnt <= (others=>'0');
			else
                if ( h_cnt = (CONST_H_FP - 1) ) then  -- horizontal sync time
                    if ( v_cnt = (CONST_V_TOTAL - 1) ) then  -- vertical counter maximum value
                        v_cnt <= (others=>'0');
                    else
                        v_cnt <= v_cnt + 1;
                    end if;
                else
                    v_cnt <= v_cnt;
                end if;
			end if;
		end if;
	End Process u_v_cnt;

    -- Vertical Sync Register
	u_vs_reg : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				vs_reg <= '0';
			else
				if ( (v_cnt = CONST_V_FP - 1) and (h_cnt = CONST_H_FP - 1) ) then  -- vertical sync begin
					vs_reg <= CONST_VS_POL;
                elsif ( (v_cnt = CONST_V_FP + CONST_V_SYNC - 1) and (h_cnt = CONST_H_FP - 1) ) then  -- vertical sync end
					vs_reg <= not vs_reg;
				else
					vs_reg <= vs_reg;
				end if;
			end if;
		end if;
	End Process u_vs_reg;

    -- Horizontal Video Active
	u_v_active : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				v_active <= '0';
			else
				if ( (v_cnt = CONST_V_FP + CONST_V_SYNC + CONST_V_BP - 1) and (h_cnt = CONST_H_FP - 1) ) then  -- vertical active begin
					v_active <= '1';
                elsif ( (v_cnt = CONST_V_TOTAL - 1) and (h_cnt = CONST_H_FP - 1) ) then  -- vertical active end
					v_active <= '0';
				else
					v_active <= v_active;
				end if;
			end if;
		end if;
	End Process u_v_active;

    -- Video Y Position
	u_active_y : Process(clk) Is
	Begin
		if ( rising_edge(clk) ) then
			if ( rst_n='0' ) then
				active_y <= (others=>'0');
			else
				if ( v_cnt >= CONST_V_FP + CONST_V_SYNC + CONST_V_BP - 1 ) then  -- vertical video active
					active_y <= v_cnt - (CONST_V_FP(11 downto 0) + CONST_V_SYNC(11 downto 0) + CONST_V_BP(11 downto 0) - 1);
				else
					active_y <= active_y;
				end if;
			end if;
		end if;
	End Process u_active_y;
	
End Architecture rtl;
