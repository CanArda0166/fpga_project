library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_top_thermal_system is
end tb_top_thermal_system;

architecture Sim of tb_top_thermal_system is
    component top_thermal_system
        Port (
            CLK_100MHz : in    STD_LOGIC;
            SW0        : in    STD_LOGIC;
            SW1        : in    STD_LOGIC;
            BTNC       : in    STD_LOGIC;
            SW15       : in    STD_LOGIC;
            SW14_9     : in    STD_LOGIC_VECTOR (5 downto 0);
            DHT11_DATA : inout STD_LOGIC;
            FAN_PWM    : out   STD_LOGIC;
            LED_GREEN  : out   STD_LOGIC;
            LED_YELLOW : out   STD_LOGIC;
            LED_RED    : out   STD_LOGIC;
            BUZZER     : out   STD_LOGIC
        );
    end component;

    signal clk        : STD_LOGIC := '0';
    signal sw0        : STD_LOGIC := '0';
    signal sw1        : STD_LOGIC := '0';
    signal btnc       : STD_LOGIC := '0';
    signal sw15       : STD_LOGIC := '0';
    signal sw14_9     : STD_LOGIC_VECTOR (5 downto 0) := (others => '0');
    signal dht11_data : STD_LOGIC := 'Z';
    signal fan_pwm    : STD_LOGIC;
    signal led_green  : STD_LOGIC;
    signal led_yellow : STD_LOGIC;
    signal led_red    : STD_LOGIC;
    signal buzzer     : STD_LOGIC;

    constant CLK_PERIOD : time := 10 ns; -- 100 MHz
begin

    UUT : top_thermal_system
        port map (
            CLK_100MHz => clk,
            SW0        => sw0,
            SW1        => sw1,
            BTNC       => btnc,
            SW15       => sw15,
            SW14_9     => sw14_9,
            DHT11_DATA => dht11_data,
            FAN_PWM    => fan_pwm,
            LED_GREEN  => led_green,
            LED_YELLOW => led_yellow,
            LED_RED    => led_red,
            BUZZER     => buzzer
        );

    -- 100 MHz Saat Uretimi
    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    -- Test Senaryosu (Sicaklik Taramasi, Histerezis ve CRITICAL Kilidi)
    stim_proc : process
    begin
        -- 1. Baslangic: Sistem Kapali (IDLE)
        sw0    <= '0';
        sw15   <= '1'; -- Test Modu Aktif
        sw14_9 <= std_logic_vector(to_unsigned(28, 6)); -- 28 C
        wait for 100 ns;

        -- 2. Sistemi Ac -> 28 C (SAFE: Yesil LED ON, Fan OFF)
        sw0 <= '1';
        wait for 20 us;

        -- 3. Sicaklik 32 C -> (WARM: Fan %50 PWM)
        sw14_9 <= std_logic_vector(to_unsigned(32, 6));
        wait for 20 us;

        -- 4. Histerezis Testi: 30 C'ye dusur -> Hala WARM kalmali (29 C altina inmedi)
        sw14_9 <= std_logic_vector(to_unsigned(30, 6));
        wait for 20 us;

        -- 5. Histerezis Siniri: 29 C'ye dusur -> SAFE durumuna donmeli
        sw14_9 <= std_logic_vector(to_unsigned(29, 6));
        wait for 20 us;

        -- 6. Sicaklik 38 C -> (HOT: Fan %100 PWM, Buzzer Surekli ON)
        sw14_9 <= std_logic_vector(to_unsigned(38, 6));
        wait for 20 us;

        -- 7. Sicaklik 46 C -> (CRITICAL: Fan %0 SHUTDOWN, Kilitli Durum)
        sw14_9 <= std_logic_vector(to_unsigned(46, 6));
        wait for 20 us;

        -- 8. Kilit Testi: Sicakligi 25 C'ye dusur -> CRITICAL kilitli kalmali!
        sw14_9 <= std_logic_vector(to_unsigned(25, 6));
        wait for 20 us;

        -- 9. Manuel Reset (BTNC = 1) -> IDLE ve ardindan SAFE durumuna gecmeli
        btnc <= '1';
        wait for 50 ns;
        btnc <= '0';
        wait for 20 us;

        wait;
    end process;

end Sim;