library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_thermal_system is
    Port (
        CLK_100MHz : in    STD_LOGIC;
        SW0        : in    STD_LOGIC;
        SW1        : in    STD_LOGIC;
        BTNC       : in    STD_LOGIC;
        SW15       : in    STD_LOGIC;
        SW14_9     : in    STD_LOGIC_VECTOR (5 downto 0);
        DHT11_DATA : inout STD_LOGIC; -- Week 11'de baglanacak
        FAN_PWM    : out   STD_LOGIC;
        LED_GREEN  : out   STD_LOGIC;
        LED_YELLOW : out   STD_LOGIC;
        LED_RED    : out   STD_LOGIC;
        BUZZER     : out   STD_LOGIC
    );
end top_thermal_system;

architecture Structural of top_thermal_system is

    -- Ic Baglanti Sinyalleri
    signal s_sw0, s_sw1, s_btnc, s_sw15 : STD_LOGIC;
    signal s_sw14_9    : STD_LOGIC_VECTOR (5 downto 0);
    signal s_live_temp : STD_LOGIC_VECTOR (7 downto 0) := "00011001"; -- Week 10 dummy: 25 C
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

begin

    -- DHT11 pini Week 11'e kadar yuksek empedansta (Z) tutulur
    DHT11_DATA <= 'Z';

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

    U2_MUX : temp_mux
        port map (
            SW15_sync   => s_sw15,
            live_temp   => s_live_temp,
            SW14_9_sync => s_sw14_9,
            active_temp => s_act_temp
        );

    U3_FSM : thermal_ctrl_fsm
        port map (
            CLK_100MHz  => CLK_100MHz,
            SW0_sync    => s_sw0,
            BTNC_sync   => s_btnc,
            active_temp => s_act_temp,
            state_code  => s_state
        );

    U4_PWM : pwm_gen
        port map (
            CLK_100MHz => CLK_100MHz,
            state_code => s_state,
            FAN_PWM    => FAN_PWM
        );

    U5_OUT : led_buzzer_ctrl
        port map (
            CLK_100MHz => CLK_100MHz,
            state_code => s_state,
            LED_GREEN  => LED_GREEN,
            LED_YELLOW => LED_YELLOW,
            LED_RED    => LED_RED,
            BUZZER     => BUZZER
        );

end Structural;