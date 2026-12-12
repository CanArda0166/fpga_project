library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_lcd_controller is
end tb_lcd_controller;

architecture Sim of tb_lcd_controller is
    component lcd_controller
        Generic (
            CLK_PER_US    : integer := 100;
            POWERON_US    : integer := 40000;
            INIT_WAIT1_US : integer := 4500;
            INIT_WAIT2_US : integer := 150;
            CLEAR_US      : integer := 2000;
            CMD_US        : integer := 50;
            E_PULSE_US    : integer := 2;
            REFRESH_US    : integer := 100000
        );
        Port (
            CLK_100MHz  : in  STD_LOGIC;
            RST         : in  STD_LOGIC;
            SW1_sync    : in  STD_LOGIC;
            active_temp : in  STD_LOGIC_VECTOR (7 downto 0);
            humidity    : in  STD_LOGIC_VECTOR (7 downto 0);
            state_code  : in  STD_LOGIC_VECTOR (2 downto 0);
            LCD_DATA    : out STD_LOGIC_VECTOR (7 downto 0);
            LCD_RS      : out STD_LOGIC;
            LCD_E       : out STD_LOGIC
        );
    end component;

    signal clk         : STD_LOGIC := '0';
    signal rst         : STD_LOGIC := '1';
    signal sw1_sync    : STD_LOGIC := '0';
    signal active_temp : STD_LOGIC_VECTOR (7 downto 0) := std_logic_vector(to_unsigned(28, 8));
    signal humidity    : STD_LOGIC_VECTOR (7 downto 0) := std_logic_vector(to_unsigned(55, 8));
    signal state_code  : STD_LOGIC_VECTOR (2 downto 0) := "001";
    signal lcd_data    : STD_LOGIC_VECTOR (7 downto 0);
    signal lcd_rs      : STD_LOGIC;
    signal lcd_e       : STD_LOGIC;

    constant CLK_PERIOD : time := 10 ns;

    procedure expect_byte (
        signal e_sig      : in STD_LOGIC;
        signal rs_sig     : in STD_LOGIC;
        signal data_sig   : in STD_LOGIC_VECTOR (7 downto 0);
        constant exp_rs   : in STD_LOGIC;
        constant exp_data : in STD_LOGIC_VECTOR (7 downto 0);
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
        signal data_sig : in STD_LOGIC_VECTOR (7 downto 0);
        constant exp_s  : in string
    ) is
        variable exp_byte : STD_LOGIC_VECTOR (7 downto 0);
    begin
        for idx in 1 to exp_s'length loop
            exp_byte := std_logic_vector(to_unsigned(character'pos(exp_s(idx)), 8));
            wait until falling_edge(e_sig);
            assert rs_sig = '1' and data_sig = exp_byte
                report "FAIL LCD char mismatch in string: " & exp_s severity failure;
        end loop;
    end procedure;

begin

    UUT : lcd_controller
        generic map (
            CLK_PER_US    => 100,
            POWERON_US    => 10, -- Simülasyon hizi icin olceklendi
            INIT_WAIT1_US => 5,
            INIT_WAIT2_US => 3,
            CLEAR_US      => 4,
            CMD_US        => 2,
            E_PULSE_US    => 1,
            REFRESH_US    => 10
        )
        port map (
            CLK_100MHz  => clk,
            RST         => rst,
            SW1_sync    => sw1_sync,
            active_temp => active_temp,
            humidity    => humidity,
            state_code  => state_code,
            LCD_DATA    => lcd_data,
            LCD_RS      => lcd_rs,
            LCD_E       => lcd_e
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
        rst <= '1';
        sw1_sync <= '0';
        active_temp <= std_logic_vector(to_unsigned(28, 8));
        humidity    <= std_logic_vector(to_unsigned(55, 8));
        state_code  <= "001"; -- SAFE
        wait for 50 ns;
        rst <= '0';

        -- HD44780 Baslatma Komutlari (6 adet)
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"38", "Init 0x38 #1");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"38", "Init 0x38 #2");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"38", "Init 0x38 #3");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"0C", "Init 0x0C Display ON");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"06", "Init 0x06 Entry Mode");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"01", "Init 0x01 Clear");

        -- 1. Tur: SW1 = 0 (TEMP: 28 C) ve SAFE (FAN: OFF)
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"80", "Line1 Addr");
        expect_string(lcd_e, lcd_rs, lcd_data, "TEMP: 28 C      ");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"C0", "Line2 Addr");
        expect_string(lcd_e, lcd_rs, lcd_data, "FAN: OFF        ");

        -- Yenileme beklemesinde girisleri degistir: SW1 = 1 (HUM: 64 %), WARM
        wait for 2 us;
        sw1_sync   <= '1';
        humidity   <= std_logic_vector(to_unsigned(64, 8));
        state_code <= "010";

        -- 2. Tur: HUM: 64 % ve FAN: SLOW
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"80", "Line1 Addr #2");
        expect_string(lcd_e, lcd_rs, lcd_data, "HUM: 64 %       ");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"C0", "Line2 Addr #2");
        expect_string(lcd_e, lcd_rs, lcd_data, "FAN: SLOW       ");

        -- 3. Tur: SW1 = 0 (TEMP: 39 C), HOT
        wait for 2 us;
        sw1_sync    <= '0';
        active_temp <= std_logic_vector(to_unsigned(39, 8));
        state_code  <= "011";
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"80", "Line1 Addr #3");
        expect_string(lcd_e, lcd_rs, lcd_data, "TEMP: 39 C      ");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"C0", "Line2 Addr #3");
        expect_string(lcd_e, lcd_rs, lcd_data, "FAN: FAST       ");

        -- 4. Tur: TEMP: 47 C, CRITICAL
        wait for 2 us;
        active_temp <= std_logic_vector(to_unsigned(47, 8));
        state_code  <= "100";
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"80", "Line1 Addr #4");
        expect_string(lcd_e, lcd_rs, lcd_data, "TEMP: 47 C      ");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"C0", "Line2 Addr #4");
        expect_string(lcd_e, lcd_rs, lcd_data, "SHUTDOWN!       ");

        -- 5. Tur: IDLE
        wait for 2 us;
        state_code  <= "000";
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"80", "Line1 Addr #5");
        expect_string(lcd_e, lcd_rs, lcd_data, "TEMP: 47 C      ");
        expect_byte(lcd_e, lcd_rs, lcd_data, '0', x"C0", "Line2 Addr #5");
        expect_string(lcd_e, lcd_rs, lcd_data, "FAN: OFF (IDLE) ");

        report "ALL LCD_CONTROLLER UNIT TESTS PASSED!" severity note;
        wait;
    end process;

end Sim;
