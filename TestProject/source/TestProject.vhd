----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/08/2026 08:18:14 PM
-- Design Name: 
-- Module Name: TestProject - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.ALL;

Entity TestProject Is
    Port
    (
        RstB    : in  std_logic;                        -- PL KEY1 (active low)
        Clk50   : in  std_logic;                        -- PL_GCLK 50 MHz
        LED     : out std_logic_vector( 3 downto 0 )    -- PL LED1..4 (active low)
    );
End Entity TestProject;

Architecture rtl Of TestProject Is
------------------------------------------------------------------------------
-- signal declaration
------------------------------------------------------------------------------
    signal  rLED    : std_logic_vector( 3 downto 0 );

Begin

    LED(3 downto 0) <= rLED(3 downto 0);

    u_rLED : Process (Clk50) Is
    Begin
        if ( rising_edge(Clk50) ) then
            if ( RstB = '0' ) then
                rLED(3 downto 0) <= "1111";
            else
                rLED(3 downto 0) <= "0000";
            end if;
        end if;
    End Process u_rLED;

End Architecture rtl;
