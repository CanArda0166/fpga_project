library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_thermal_system is
    Generic (
        DHT_SAMPLE_WAIT_US : integer := 2000000; -- Gercek donanim: 2 sn
        DHT_START_LOW_US   : integer := 18000;   -- Gercek donanim: 18 ms
        LCD_POWERON_US     : integer := 40000;   -- Gercek donanim: 40 ms
        LCD_INIT_WAIT1_US  : integer := 4500;    -- Gercek donanim: 4.5 ms
        LCD_INIT_WAIT2_US  : integer := 150;     -- Gercek donanim: 150 us
        LCD_CLEAR_US       : integer := 2000;    -- Gercek donanim: 2 ms
        LCD_CMD_US         : integer := 50;      -- Gercek donanim: 50 us
        LCD_E_PULSE_US     : integer := 2;       -- Gercek donanim: 2 us
        LCD_REFRESH_US     : integer := 100000;  -- Gercek donanim: 100 ms
        PWM_CLK_DIV        : integer := 64       -- L293D icin ~1.53 kHz PWM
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
        OB_LED_STATE : out   STD_LOGIC_VECTOR (4 downto 0); -- LD0=IDLE .. LD4=CRITICAL
        OB_LED_VALID : out   STD_LOGIC;                     -- LD14=DHT11 valid
        OB_LED_ERR   : out   STD_LOGIC                      -- LD15=DHT11 error
    );
end top_thermal_system;

architecture Structural of top_thermal_system is

    -- Ic Baglanti Sinyalleri
    signal s_sw0, s_sw1, s_btnc, s_sw15 : STD_LOGIC;
    signal s_sw14_9    : STD_LOGIC_VECTOR (5 downto 0);
    signal s_live_temp : STD_LOGIC_VECTOR (7 downto 0);
    signal s_humidity  : STD_LOGIC_VECTOR (7 downto 0);
    signal s_dht_valid : STD_LOGIC;
    signal s_dht_err   : STD_LOGIC;
    signal s_act_temp  : STD_LOGIC_VECTOR (7 downto 0);
    signal s_state     : STD_LOGIC_VECTOR (2 downto 0);

    -- Alt Modullerin Bilesen (Component) Tanimlari
    component input_sync
        Port (
            CLK_100MHz  : in  STD_LOGIC;
            SW0_in      : in  STD_LOGIC;
            SW1_in      : in  STD_LOGIC;
            BTNC_in     : in  STD_LOGIC;
            SW15_in     : in  STD_LOGIC;
            SW14_9_in   : in  STD_LOGIC_VECTOR (5 downto 0);
            SW0_sync    : out STD_LOGIC;
            SW1_sync    : out STD_LOGIC;
            BTNC_sync   : out STD_LOGIC;
            SW15_sync   : out STD_LOGIC;
            SW14_9_sync : out STD_LOGIC_VECTOR (5 downto 0)
        );
    end component;

    component dht11_fsm
        Generic (
            CLK_PER_US     : integer := 100;
            SAMPLE_WAIT_US : integer := 2000000;
            START_LOW_US   : integer := 18000;
            START_HIGH_US  : integer := 30;
            TIMEOUT_US     : integer := 200;
            BIT_THRESH_US  : integer := 45
        );
        Port (
            CLK_100MHz : in    STD_LOGIC;
            RST        : in    STD_LOGIC;
            DHT11_DATA : inout STD_LOGIC;
            temp_out   : out   STD_LOGIC_VECTOR (7 downto 0);
            hum_out    : out   STD_LOGIC_VECTOR (7 downto 0);
            data_valid : out   STD_LOGIC;
            error_flag : out   STD_LOGIC
        );
    end component;

    component temp_mux
        Port (
            SW15_sync    : in  STD_LOGIC;
            live_temp    : in  STD_LOGIC_VECTOR (7 downto 0);
            SW14_9_sync  : in  STD_LOGIC_VECTOR (5 downto 0);
            active_temp  : out STD_LOGIC_VECTOR (7 downto 0)
        );
    end component;

    component thermal_ctrl_fsm
        Port (
            CLK_100MHz  : in  STD_LOGIC;
            SW0_sync    : in  STD_LOGIC;
            BTNC_sync   : in  STD_LOGIC;
            active_temp : in  STD_LOGIC_VECTOR (7 downto 0);
            state_code  : out STD_LOGIC_VECTOR (2 downto 0)
        );
    end component;

    component pwm_gen
        Generic (
            CLK_DIV : integer := 64
        );
        Port (
            CLK_100MHz : in  STD_LOGIC;
            state_code : in  STD_LOGIC_VECTOR (2 downto 0);
            FAN_PWM    : out STD_LOGIC
        );
    end component;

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

    component seven_seg_ctrl
        Port (
            CLK_100MHz  : in  STD_LOGIC;
            SW1_sync    : in  STD_LOGIC;
            active_temp : in  STD_LOGIC_VECTOR (7 downto 0);
            humidity    : in  STD_LOGIC_VECTOR (7 downto 0);
            state_code  : in  STD_LOGIC_VECTOR (2 downto 0);
            SEG         : out STD_LOGIC_VECTOR (6 downto 0);
            AN          : out STD_LOGIC_VECTOR (3 downto 0)
        );
    end component;

begin

    U1_SYNC : input_sync
        port map (
            CLK_100MHz  => CLK_100MHz,
            SW0_in      => SW0,
            SW1_in      => SW1,
            BTNC_in     => BTNC,
            SW15_in     => SW15,
            SW14_9_in   => SW14_9,
            SW0_sync    => s_sw0,
            SW1_sync    => s_sw1,
            BTNC_sync   => s_btnc,
            SW15_sync   => s_sw15,
            SW14_9_sync => s_sw14_9
        );

    -- SW0=0 (IDLE) iken de canli telemetri okunmasi icin RST='0' tutulur
    U2_DHT : dht11_fsm
        generic map (
            CLK_PER_US     => 100,
            SAMPLE_WAIT_US => DHT_SAMPLE_WAIT_US,
            START_LOW_US   => DHT_START_LOW_US,
            START_HIGH_US  => 30,
            TIMEOUT_US     => 200,
            BIT_THRESH_US  => 45
        )
        port map (
            CLK_100MHz => CLK_100MHz,
            RST        => '0',
            DHT11_DATA => DHT11_DATA,
            temp_out   => s_live_temp,
            hum_out    => s_humidity,
            data_valid => s_dht_valid,
            error_flag => s_dht_err
        );

    U3_MUX : temp_mux
        port map (
            SW15_sync   => s_sw15,
            live_temp   => s_live_temp,
            SW14_9_sync => s_sw14_9,
            active_temp => s_act_temp
        );

    U4_FSM : thermal_ctrl_fsm
        port map (
            CLK_100MHz  => CLK_100MHz,
            SW0_sync    => s_sw0,
            BTNC_sync   => s_btnc,
            active_temp => s_act_temp,
            state_code  => s_state
        );

    U5_PWM : pwm_gen
        generic map (
            CLK_DIV => PWM_CLK_DIV
        )
        port map (
            CLK_100MHz => CLK_100MHz,
            state_code => s_state,
            FAN_PWM    => FAN_PWM
        );

    U6_OUT : led_buzzer_ctrl
        port map (
            CLK_100MHz => CLK_100MHz,
            state_code => s_state,
            LED_GREEN  => LED_GREEN,
            LED_YELLOW => LED_YELLOW,
            LED_RED    => LED_RED,
            BUZZER     => BUZZER
        );

    -- SW0=0 (IDLE) iken de canli LCD telemetri gostermesi icin RST='0' tutulur
    U7_LCD : lcd_controller
        generic map (
            CLK_PER_US    => 100,
            POWERON_US    => LCD_POWERON_US,
            INIT_WAIT1_US => LCD_INIT_WAIT1_US,
            INIT_WAIT2_US => LCD_INIT_WAIT2_US,
            CLEAR_US      => LCD_CLEAR_US,
            CMD_US        => LCD_CMD_US,
            E_PULSE_US    => LCD_E_PULSE_US,
            REFRESH_US    => LCD_REFRESH_US
        )
        port map (
            CLK_100MHz  => CLK_100MHz,
            RST         => '0',
            SW1_sync    => s_sw1,
            active_temp => s_act_temp,
            humidity    => s_humidity,
            state_code  => s_state,
            LCD_DATA    => LCD_DATA,
            LCD_RS      => LCD_RS,
            LCD_E       => LCD_E
        );

    U8_7SEG : seven_seg_ctrl
        port map (
            CLK_100MHz  => CLK_100MHz,
            SW1_sync    => s_sw1,
            active_temp => s_act_temp,
            humidity    => s_humidity,
            state_code  => s_state,
            SEG         => SEG,
            AN          => AN
        );

    -- Basys 3 dahili durum LED'leri (LD0=IDLE .. LD4=CRITICAL)
    with s_state select
        OB_LED_STATE <= "00001" when "000", -- IDLE     -> LD0
                        "00010" when "001", -- SAFE     -> LD1
                        "00100" when "010", -- WARM     -> LD2
                        "01000" when "011", -- HOT      -> LD3
                        "10000" when "100", -- CRITICAL -> LD4
                        "00001" when others;

    OB_LED_VALID <= s_dht_valid; -- LD14
    OB_LED_ERR   <= s_dht_err;   -- LD15

end Structural;
