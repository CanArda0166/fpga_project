library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_lcd_controller is
end tb_lcd_controller;

architecture Sim of tb_lcd_controller is
    signal clk         : STD_LOGIC := '0';
    signal rst         : STD_LOGIC := '1';
    signal sw_mode     : STD_LOGIC := '0';
    signal val_valid   : STD_LOGIC := '1';
    signal active_temp : STD_LOGIC_VECTOR(7 downto 0) := std_logic_vector(to_unsigned(28, 8));
    signal live_hum    : STD_LOGIC_VECTOR(7 downto 0) := std_logic_vector(to_unsigned(54, 8));
    signal state_code  : STD_LOGIC_VECTOR(2 downto 0) := "001"; -- SAFE
    signal lcd_rs      : STD_LOGIC;
    signal lcd_e       : STD_LOGIC;
    signal lcd_data    : STD_LOGIC_VECTOR(7 downto 0);

    constant CLK_PERIOD : time := 10 ns; -- 100 MHz

    procedure expect_byte (
        signal e_sig      : in STD_LOGIC;
        signal rs_sig     : in STD_LOGIC;
        signal data_sig   : in STD_LOGIC_VECTOR(7 downto 0);
        constant exp_rs   : in STD_LOGIC;
        constant exp_data : in STD_LOGIC_VECTOR(7 downto 0);
        constant label_s  : in string
    ) is
    begin
        wait until falling_edge(e_sig);
        assert rs_sig = exp_rs and data_sig = exp_data
            report "FAIL " & label_s severity failure;
    end procedure;

    procedure expect_string (
        signal e_sig    : in STD_LOGIC;
        signal rs_sig   : in STD_LOGIC;
        signal data_sig : in STD_LOGIC_VECTOR(7 downto 0);
        constant exp_s  : in string
    ) is
        variable exp_byte : STD_LOGIC_VECTOR(7 downto 0);
    begin
        for idx in 1 to exp_s'length loop
            exp_byte := std_logic_vector(to_unsigned(character'pos(exp_s(idx)), 8));
            wait until falling_edge(e_sig);
            assert rs_sig = '1' and data_sig = exp_byte
                report "FAIL LCD char mismatch in string: " & exp_s severity failure;
        end loop;
    end procedure;

begin
    uut : entity work.lcd_controller
        port map (
            clk         => clk,
            rst         => rst,
            sw_mode     => sw_mode,
            val_valid   => val_valid,
            active_temp => active_temp,
            live_hum    => live_hum,
            state_code  => state_code,
            lcd_rs      => lcd_rs,
            lcd_e       => lcd_e,
            lcd_data    => lcd_data
        );

    clk_proc : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    stim_proc : process
    begin
        rst         <= '1';
        sw_mode     <= '0';
        val_valid   <= '1';
        active_temp <= std_logic_vector(to_unsigned(28, 8));
        live_hum    <= std_logic_vector(to_unsigned(54, 8));
        state_code  <= "001"; -- SAFE
        wait for 100 ns;
        rst <= '0';

        -- HD44780 6-step initialization sequence
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"38", "Init 0x38 #1");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"38", "Init 0x38 #2");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"38", "Init 0x38 #3");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"0C", "Init 0x0C Display ON");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"06", "Init 0x06 Entry Mode");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"01", "Init 0x01 Clear");

        -- Refresh 1: TEMP mode (28 C) + SAFE ("FAN: OFF        ")
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"80", "Line1 Addr #1");
        expect_string(lcd_e, lcd_rs, lcd_data, "TEMP: 28 C      ");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"C0", "Line2 Addr #1");
        expect_string(lcd_e, lcd_rs, lcd_data, "FAN: OFF        ");

        -- Switch before next refresh (after last char of Refresh 1, ~1.9 ms until step 34)
        sw_mode    <= '1';
        val_valid  <= '1';
        state_code <= "010"; -- WARM

        -- Refresh 2: HUM mode (54 %) + WARM ("FAN: SLOW       ")
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"80", "Line1 Addr #2");
        expect_string(lcd_e, lcd_rs, lcd_data, "HUM:  54 %      ");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"C0", "Line2 Addr #2");
        expect_string(lcd_e, lcd_rs, lcd_data, "FAN: SLOW       ");

        -- Switch to invalid reading + CRITICAL shutdown
        sw_mode    <= '0';
        val_valid  <= '0';
        state_code <= "100"; -- CRITICAL

        -- Refresh 3: Invalid placeholder ("TEMP: -- C      ") + CRITICAL ("SHUTDOWN!       ")
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"80", "Line1 Addr #3");
        expect_string(lcd_e, lcd_rs, lcd_data, "TEMP: -- C      ");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"C0", "Line2 Addr #3");
        expect_string(lcd_e, lcd_rs, lcd_data, "SHUTDOWN!       ");

        report "ALL LCD_CONTROLLER UNIT TESTS PASSED!" severity note;
        wait;
    end process;
end Sim;
