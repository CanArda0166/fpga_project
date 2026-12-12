library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_led_buzzer_ctrl is
end tb_led_buzzer_ctrl;

architecture Sim of tb_led_buzzer_ctrl is
    component led_buzzer_ctrl
        Port (
            CLK_100MHz : in  STD_LOGIC;
            state_code : in  STD_LOGIC_VECTOR (2 downto 0);
            LED_GREEN  : out STD_LOGIC;
            LED_YELLOW : out STD_LOGIC;
            LED_RED    : out STD_LOGIC;
            BUZZER     : out STD_LOGIC
        );
    end component;

    signal clk        : STD_LOGIC := '0';
    signal state_code : STD_LOGIC_VECTOR (2 downto 0) := "000";
    signal led_green  : STD_LOGIC;
    signal led_yellow : STD_LOGIC;
    signal led_red    : STD_LOGIC;
    signal buzzer     : STD_LOGIC;

    constant CLK_PERIOD : time := 10 ns;
begin

    UUT : led_buzzer_ctrl
        port map (
            CLK_100MHz => clk,
            state_code => state_code,
            LED_GREEN  => led_green,
            LED_YELLOW => led_yellow,
            LED_RED    => led_red,
            BUZZER     => buzzer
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
        -- IDLE
        state_code <= "000";
        wait for 50 ns;
        assert led_green = '0' and led_yellow = '0' and led_red = '0' and buzzer = '0'
            report "FAIL: IDLE outputs must be 0" severity failure;

        -- SAFE
        state_code <= "001";
        wait for 50 ns;
        assert led_green = '1' and led_yellow = '0' and led_red = '0' and buzzer = '0'
            report "FAIL: SAFE expected LED_GREEN=1" severity failure;

        -- WARM
        state_code <= "010";
        wait for 50 ns;
        assert led_green = '0' and led_red = '0' and buzzer = '0'
            report "FAIL: WARM expected only LED_YELLOW driven" severity failure;

        -- HOT
        state_code <= "011";
        wait for 50 ns;
        assert led_green = '0' and led_yellow = '0' and buzzer = '1'
            report "FAIL: HOT expected BUZZER=1" severity failure;

        -- CRITICAL (ilk 0.2 sn icinde beep_sig = '1')
        state_code <= "100";
        wait for 50 ns;
        assert led_green = '0' and led_yellow = '0' and led_red = '0' and buzzer = '1'
            report "FAIL: CRITICAL expected LEDs=0 and BUZZER=1 during beep window" severity failure;

        report "ALL LED_BUZZER_CTRL UNIT TESTS PASSED!" severity note;
        wait;
    end process;

end Sim;
