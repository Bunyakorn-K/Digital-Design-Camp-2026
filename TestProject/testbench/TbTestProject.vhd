library IEEE;
use IEEE.std_logic_1164.ALL;

Entity TbTestProject Is
End Entity TbTestProject;

Architecture sim Of TbTestProject Is

    signal RstB     : std_logic := '0';
    signal Clk50    : std_logic := '0';
    signal LED      : std_logic_vector(3 downto 0);
    signal bEndSim  : boolean := false;

    Component TestProject Is
        Port
        (
            RstB    : in  std_logic;
            Clk50   : in  std_logic;
            LED     : out std_logic_vector(3 downto 0)
        );
    End Component TestProject;

Begin

    -- 50 MHz Clock (Period = 20 ns)
    u_Clk50 : Process
    Begin
        if ( not bEndSim ) then
            Clk50 <= '0'; wait for 10 ns;
            Clk50 <= '1'; wait for 10 ns;
        else
            wait;
        end if;
    End Process u_Clk50;

    -- Design Under Test (DUT)
    u_TestProject : TestProject
    Port Map
    (
        RstB    => RstB,
        Clk50   => Clk50,
        LED     => LED
    );

    -- Stimulus (0 to 4 us)
    u_Stim : Process
    Begin
        RstB <= '0';
        wait for 995 ns;
        RstB <= '1';
        wait for 1000 ns;
        RstB <= '0';
        wait for 1000 ns;
        RstB <= '1';
        wait for 995 ns;

        bEndSim <= true;
        report "### End Simulation ###" severity note;
        wait;
    End Process u_Stim;

End Architecture sim;