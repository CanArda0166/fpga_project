library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_thermal_ctrl_fsm is
end tb_thermal_ctrl_fsm;

architecture Sim of tb_thermal_ctrl_fsm is
    component thermal_ctrl_fsm
        Port (
            CLK_100MHz  : in  STD_LOGIC;
            SW0_sync    : in  STD_LOGIC;
            BTNC_sync   : in  STD_LOGIC;
            active_temp : in  STD_LOGIC_VECTOR (7 downto 0);
            state_code  : out STD_LOGIC_VECTOR (2 downto 0)
        );
    end component;

    signal clk         : STD_LOGIC := '0';
    signal sw0_sync    : STD_LOGIC := '0';
    signal btnc_sync   : STD_LOGIC := '0';
    signal active_temp : STD_LOGIC_VECTOR (7 downto 0) := (others => '0');
    signal state_code  : STD_LOGIC_VECTOR (2 downto 0);

    constant CLK_PERIOD : time := 10 ns;
begin

    UUT : thermal_ctrl_fsm
        port map (
            CLK_100MHz  => clk,
            SW0_sync    => sw0_sync,
            BTNC_sync   => btnc_sync,
            active_temp => active_temp,
            state_code  => state_code
        );

    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    stim_proc : process
    begin
        -- IDLE (SW0 = 0)
        sw0_sync <= '0';
        btnc_sync <= '0';
        active_temp <= std_logic_vector(to_unsigned(25, 8));
        wait for 30 ns;
        assert state_code = "000" report "FAIL: Expected IDLE" severity failure;

        -- SAFE (25 C)
        sw0_sync <= '1';
        wait for 30 ns;
        assert state_code = "001" report "FAIL: Expected SAFE at 25C" severity failure;

        -- WARM (31 C)
        active_temp <= std_logic_vector(to_unsigned(31, 8));
        wait for 30 ns;
        assert state_code = "010" report "FAIL: Expected WARM at 31C" severity failure;

        -- Histerezis WARM -> 30 C'de WARM kalmali
        active_temp <= std_logic_vector(to_unsigned(30, 8));
        wait for 30 ns;
        assert state_code = "010" report "FAIL: Hysteresis broken at 30C" severity failure;

        -- Histerezis WARM -> 29 C'de SAFE olmali
        active_temp <= std_logic_vector(to_unsigned(29, 8));
        wait for 30 ns;
        assert state_code = "001" report "FAIL: Expected SAFE at 29C" severity failure;

        -- HOT (35 C)
        active_temp <= std_logic_vector(to_unsigned(35, 8));
        wait for 30 ns;
        assert state_code = "011" report "FAIL: Expected HOT at 35C" severity failure;

        -- Histerezis HOT -> 34 C'de WARM olmali
        active_temp <= std_logic_vector(to_unsigned(34, 8));
        wait for 30 ns;
        assert state_code = "010" report "FAIL: Expected WARM at 34C" severity failure;

        -- CRITICAL (45 C)
        active_temp <= std_logic_vector(to_unsigned(45, 8));
        wait for 30 ns;
        assert state_code = "100" report "FAIL: Expected CRITICAL at 45C" severity failure;

        -- Kilit testi: 20 C'ye dusunce bile CRITICAL kalmali
        active_temp <= std_logic_vector(to_unsigned(20, 8));
        wait for 50 ns;
        assert state_code = "100" report "FAIL: CRITICAL did not stay latched" severity failure;

        -- BTNC ile kilit acma -> IDLE -> SAFE
        btnc_sync <= '1';
        wait for 20 ns;
        assert state_code = "000" report "FAIL: Expected IDLE on BTNC" severity failure;
        btnc_sync <= '0';
        wait for 30 ns;
        assert state_code = "001" report "FAIL: Expected SAFE after BTNC release" severity failure;

        -- SW0 = 0 ile kapatma
        sw0_sync <= '0';
        wait for 20 ns;
        assert state_code = "000" report "FAIL: Expected IDLE when SW0=0" severity failure;

        report "ALL THERMAL_CTRL_FSM UNIT TESTS PASSED!" severity note;
        wait;
    end process;

end Sim;
