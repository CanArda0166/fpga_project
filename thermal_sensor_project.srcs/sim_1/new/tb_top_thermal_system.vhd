library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_top_thermal_system is
end tb_top_thermal_system;

architecture Sim of tb_top_thermal_system is
    component top_thermal_system
        Generic (
            DHT_SAMPLE_WAIT_US : integer := 2000000;
            DHT_START_LOW_US   : integer := 18000;
            LCD_POWERON_US     : integer := 40000;
            LCD_INIT_WAIT1_US  : integer := 4500;
            LCD_INIT_WAIT2_US  : integer := 150;
            LCD_CLEAR_US       : integer := 2000;
            LCD_CMD_US         : integer := 50;
            LCD_E_PULSE_US     : integer := 2;
            LCD_REFRESH_US     : integer := 100000;
            PWM_CLK_DIV        : integer := 64
        );
        Port (
            CLK_100MHz   : in    STD_LOGIC;
            SW0          : in    STD_LOGIC;
            SW1          : in    STD_LOGIC;
            BTNC         : in    STD_LOGIC;
            SW15         : in    STD_LOGIC;
            SW14_9       : in    STD_LOGIC_VECTOR (5 downto 0);
            DHT11_DATA   : inout STD_LOGIC;
            FAN_PWM      : out   STD_LOGIC;
            LED_GREEN    : out   STD_LOGIC;
            LED_YELLOW   : out   STD_LOGIC;
            LED_RED      : out   STD_LOGIC;
            BUZZER       : out   STD_LOGIC;
            LCD_DATA     : out   STD_LOGIC_VECTOR (7 downto 0);
            LCD_RS       : out   STD_LOGIC;
            LCD_E        : out   STD_LOGIC;
            SEG          : out   STD_LOGIC_VECTOR (6 downto 0);
            AN           : out   STD_LOGIC_VECTOR (3 downto 0);
            OB_LED_STATE : out   STD_LOGIC_VECTOR (4 downto 0);
            OB_LED_VALID : out   STD_LOGIC;
            OB_LED_ERR   : out   STD_LOGIC
        );
    end component;

    signal clk          : STD_LOGIC := '0';
    signal sw0          : STD_LOGIC := '0';
    signal sw1          : STD_LOGIC := '0';
    signal btnc         : STD_LOGIC := '0';
    signal sw15         : STD_LOGIC := '0';
    signal sw14_9       : STD_LOGIC_VECTOR (5 downto 0) := (others => '0');
    signal dht11_data   : STD_LOGIC := 'Z';
    signal fan_pwm      : STD_LOGIC;
    signal led_green    : STD_LOGIC;
    signal led_yellow   : STD_LOGIC;
    signal led_red      : STD_LOGIC;
    signal buzzer       : STD_LOGIC;
    signal lcd_data     : STD_LOGIC_VECTOR (7 downto 0);
    signal lcd_rs       : STD_LOGIC;
    signal lcd_e        : STD_LOGIC;
    signal seg          : STD_LOGIC_VECTOR (6 downto 0);
    signal an           : STD_LOGIC_VECTOR (3 downto 0);
    signal ob_led_state : STD_LOGIC_VECTOR (4 downto 0);
    signal ob_led_valid : STD_LOGIC;
    signal ob_led_err   : STD_LOGIC;

    constant CLK_PERIOD : time := 10 ns; -- 100 MHz

    procedure send_dht11_frame (
        signal line    : inout STD_LOGIC;
        constant frame : in    STD_LOGIC_VECTOR (39 downto 0)
    ) is
    begin
        wait until line = '0';
        wait until line /= '0';
        wait for 25 us;

        -- DHT11 handshake: 80 us low + 80 us high
        line <= '0';
        wait for 80 us;
        line <= 'Z';
        wait for 80 us;

        -- 40-bit seri veri
        for i in 39 downto 0 loop
            line <= '0';
            wait for 50 us;
            line <= 'Z';
            if frame(i) = '1' then
                wait for 70 us;
            else
                wait for 27 us;
            end if;
        end loop;

        line <= '0';
        wait for 50 us;
        line <= 'Z';
    end procedure;

begin
    -- Acik-kollektor DHT11 hatti icin zayif pull-up modeli
    dht11_data <= 'H';

    UUT : top_thermal_system
        generic map (
            DHT_SAMPLE_WAIT_US => 50,
            DHT_START_LOW_US   => 200,
            LCD_POWERON_US     => 10,
            LCD_INIT_WAIT1_US  => 5,
            LCD_INIT_WAIT2_US  => 3,
            LCD_CLEAR_US       => 4,
            LCD_CMD_US         => 2,
            LCD_E_PULSE_US     => 1,
            LCD_REFRESH_US     => 10,
            PWM_CLK_DIV        => 1
        )
        port map (
            CLK_100MHz   => clk,
            SW0          => sw0,
            SW1          => sw1,
            BTNC         => btnc,
            SW15         => sw15,
            SW14_9       => sw14_9,
            DHT11_DATA   => dht11_data,
            FAN_PWM      => fan_pwm,
            LED_GREEN    => led_green,
            LED_YELLOW   => led_yellow,
            LED_RED      => led_red,
            BUZZER       => buzzer,
            LCD_DATA     => lcd_data,
            LCD_RS       => lcd_rs,
            LCD_E        => lcd_e,
            SEG          => seg,
            AN           => an,
            OB_LED_STATE => ob_led_state,
            OB_LED_VALID => ob_led_valid,
            OB_LED_ERR   => ob_led_err
        );

    -- 100 MHz Saat Uretimi
    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    -- Tam Sistem Entegrasyon Testi (Faz A: Canli DHT11, Faz B: SW15 Test Modu)
    stim_proc : process
        variable frame_live : STD_LOGIC_VECTOR (39 downto 0);
    begin
        -- Faz A: SW15 = 0 (Canli DHT11 Modu)
        sw0    <= '0';
        sw1    <= '0';
        btnc   <= '0';
        sw15   <= '0';
        sw14_9 <= (others => '0');

        -- DHT11 paketi: Nem = 58% (0x3A), Sicaklik = 32 C (0x20), Checksum = 90 (0x5A)
        frame_live := x"3A" & x"00" & x"20" & x"00" & x"5A";
        send_dht11_frame(dht11_data, frame_live);
        wait for 20 us;

        -- SW0=0 iken IDLE kalmali ama DHT11 verisi gecerli olmali
        assert ob_led_valid = '1' and ob_led_err = '0'
            report "FAIL Phase A: DHT11 valid/err flags incorrect" severity failure;
        assert ob_led_state = "00001"
            report "FAIL Phase A: Expected IDLE when SW0=0" severity failure;

        -- SW0=1 yapinca canli 32 C -> WARM ("00100") olmali
        sw0 <= '1';
        wait for 100 ns;
        assert ob_led_state = "00100"
            report "FAIL Phase A: Expected WARM from live DHT11 (32C)" severity failure;

        -- SW1=1 (HUM gosterim modu) aktifken LCD_E sinyali aktif olarak uretilmeli
        sw1 <= '1';
        wait until rising_edge(lcd_e);
        sw1 <= '0';

        -- Faz B: SW15 = 1 (Manuel Test Modu Taramasi)
        sw15   <= '1';
        sw14_9 <= std_logic_vector(to_unsigned(28, 6)); -- 28 C
        wait for 200 ns;
        assert ob_led_state = "00010" and led_green = '1'
            report "FAIL Phase B: Expected SAFE at 28C" severity failure;

        sw14_9 <= std_logic_vector(to_unsigned(32, 6)); -- 32 C -> WARM
        wait for 200 ns;
        assert ob_led_state = "00100"
            report "FAIL Phase B: Expected WARM at 32C" severity failure;

        sw14_9 <= std_logic_vector(to_unsigned(30, 6)); -- 30 C -> Histerezis WARM
        wait for 200 ns;
        assert ob_led_state = "00100"
            report "FAIL Phase B: Hysteresis broken at 30C" severity failure;

        sw14_9 <= std_logic_vector(to_unsigned(29, 6)); -- 29 C -> SAFE
        wait for 200 ns;
        assert ob_led_state = "00010"
            report "FAIL Phase B: Expected SAFE at 29C" severity failure;

        sw14_9 <= std_logic_vector(to_unsigned(38, 6)); -- 38 C -> HOT
        wait for 200 ns;
        assert ob_led_state = "01000" and buzzer = '1'
            report "FAIL Phase B: Expected HOT and BUZZER=1 at 38C" severity failure;

        sw14_9 <= std_logic_vector(to_unsigned(46, 6)); -- 46 C -> CRITICAL
        wait for 200 ns;
        assert ob_led_state = "10000"
            report "FAIL Phase B: Expected CRITICAL at 46C" severity failure;

        sw14_9 <= std_logic_vector(to_unsigned(25, 6)); -- 25 C -> CRITICAL kilitli kalmali
        wait for 200 ns;
        assert ob_led_state = "10000"
            report "FAIL Phase B: CRITICAL did not stay latched at 25C" severity failure;

        -- BTNC ile kilit acma -> IDLE -> SAFE
        btnc <= '1';
        wait for 50 ns;
        assert ob_led_state = "00001"
            report "FAIL Phase B: Expected IDLE during BTNC=1" severity failure;
        btnc <= '0';
        wait for 200 ns;
        assert ob_led_state = "00010"
            report "FAIL Phase B: Expected SAFE after BTNC release" severity failure;

        report "ALL TOP_THERMAL_SYSTEM INTEGRATION TESTS PASSED!" severity note;
        wait;
    end process;

end Sim;
