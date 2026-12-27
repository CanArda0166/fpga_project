library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_thermal_system is
end tb_thermal_system;

architecture Behavioral of tb_thermal_system is
    constant CLK_PERIOD : time := 10 ns; -- 100 MHz
    constant STEP_TIME  : time := 2 ms;  -- Her adimda 2 tam PWM periyodu (1 kHz)

    -- Giris sinyalleri
    signal clk        : STD_LOGIC := '0';
    signal sw_en      : STD_LOGIC := '0';
    signal btn_rst    : STD_LOGIC := '0';
    signal sw_test_en : STD_LOGIC := '0';
    signal live_temp  : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal test_temp  : STD_LOGIC_VECTOR(5 downto 0) := (others => '0');

    -- Ara ve cikis sinyalleri
    signal active_temp : STD_LOGIC_VECTOR(7 downto 0);
    signal state_code  : STD_LOGIC_VECTOR(2 downto 0);
    signal motor_in1   : STD_LOGIC;
    signal motor_in2   : STD_LOGIC;
    signal led_green   : STD_LOGIC;
    signal led_yellow  : STD_LOGIC;
    signal led_red     : STD_LOGIC;
    signal buzzer      : STD_LOGIC;

    -- Kolay takip icin simülasyon faz etiketi
    signal sim_phase   : integer := 0;
begin
    -- 100 MHz Saat Ureteci
    clk_proc : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    -- 1. Sicaklik MUX
    u_mux : entity work.temp_mux
        port map (
            sw_test_en  => sw_test_en,
            live_temp   => live_temp,
            test_temp   => test_temp,
            active_temp => active_temp
        );

    -- 2. Termal Kontrol FSM
    u_fsm : entity work.thermal_ctrl_fsm
        port map (
            clk         => clk,
            sw_en       => sw_en,
            btn_rst     => btn_rst,
            active_temp => active_temp,
            state_code  => state_code
        );

    -- 3. Fan Motor PWM Kontrolcusu
    u_fan : entity work.fan_pwm_ctrl
        port map (
            clk        => clk,
            state_code => state_code,
            motor_in1  => motor_in1,
            motor_in2  => motor_in2
        );

    -- 4. LED ve Aktif-0 Buzzer Kontrolcusu
    u_led_buz : entity work.led_buzzer_ctrl
        port map (
            clk        => clk,
            state_code => state_code,
            led_green  => led_green,
            led_yellow => led_yellow,
            led_red    => led_red,
            buzzer     => buzzer
        );

    -- Test Senaryosu
    stim_proc : process
    begin
        -- FAZ 1: IDLE (sw_en = 0)
        sim_phase  <= 1;
        sw_en      <= '0';
        btn_rst    <= '0';
        sw_test_en <= '0';
        live_temp  <= std_logic_vector(to_unsigned(25, 8));
        test_temp  <= std_logic_vector(to_unsigned(25, 6));
        wait for STEP_TIME;
        assert state_code = "000" report "HATA Faz 1: IDLE (000) bekleniyordu!" severity error;

        -- FAZ 2: Sistem Aktif, Canli Sensor 28 C -> SAFE (001)
        sim_phase <= 2;
        sw_en     <= '1';
        live_temp <= std_logic_vector(to_unsigned(28, 8));
        wait for STEP_TIME;
        assert state_code = "001" report "HATA Faz 2: SAFE (001) bekleniyordu!" severity error;

        -- FAZ 3: MUX Manuel Test Modu Aktif, 32 C -> WARM (010, %65 PWM)
        sim_phase  <= 3;
        sw_test_en <= '1';
        test_temp  <= std_logic_vector(to_unsigned(32, 6));
        wait for STEP_TIME;
        assert state_code = "010" report "HATA Faz 3: WARM (010) bekleniyordu!" severity error;

        -- FAZ 4: Histerezis Kontrolu (30 C -> WARM korunur, 29 C -> SAFE)
        sim_phase <= 4;
        test_temp <= std_logic_vector(to_unsigned(30, 6));
        wait for STEP_TIME;
        assert state_code = "010" report "HATA Faz 4: 30 C'de WARM (010) korunmaliydi!" severity error;
        sim_phase <= 5;
        test_temp <= std_logic_vector(to_unsigned(29, 6));
        wait for STEP_TIME;
        assert state_code = "001" report "HATA Faz 5: 29 C'de SAFE (001) bekleniyordu!" severity error;

        -- FAZ 6: Tekrar Yukselis (31 C -> WARM, 35 C -> HOT %100 PWM + Buzzer Aktif-0)
        sim_phase <= 6;
        test_temp <= std_logic_vector(to_unsigned(31, 6));
        wait for STEP_TIME;
        assert state_code = "010" report "HATA Faz 6: 31 C'de WARM (010) bekleniyordu!" severity error;

        sim_phase <= 7;
        test_temp <= std_logic_vector(to_unsigned(35, 6));
        wait for STEP_TIME;
        assert state_code = "011" report "HATA Faz 7: 35 C'de HOT (011) bekleniyordu!" severity error;
        assert buzzer = '0'       report "HATA Faz 7: HOT durumunda buzzer aktif-0 (0) olmali!" severity error;

        -- FAZ 8: HOT -> WARM Histerezis Dususu (34 C ve 33 C)
        sim_phase <= 8;
        test_temp <= std_logic_vector(to_unsigned(34, 6));
        wait for STEP_TIME;
        assert state_code = "010" report "HATA Faz 8: 34 C'de WARM (010) olmaliydi!" severity error;
        sim_phase <= 9;
        test_temp <= std_logic_vector(to_unsigned(33, 6));
        wait for STEP_TIME;
        assert state_code = "010" report "HATA Faz 9: 33 C'de WARM (010) bekleniyordu!" severity error;

        -- FAZ 10: CRITICAL Kilidi (46 C -> CRITICAL 100, Motor OFF)
        sim_phase <= 10;
        test_temp <= std_logic_vector(to_unsigned(46, 6));
        wait for STEP_TIME;
        assert state_code = "100" report "HATA Faz 10: 46 C'de CRITICAL (100) bekleniyordu!" severity error;
        assert motor_in1  = '0'   report "HATA Faz 10: CRITICAL durumunda motor durmali!" severity error;

        -- FAZ 11: Sicaklik 25 C'ye Dusse Bile CRITICAL Kilidi Bozulmamali
        sim_phase <= 11;
        test_temp <= std_logic_vector(to_unsigned(25, 6));
        wait for STEP_TIME;
        assert state_code = "100" report "HATA Faz 11: Kilitli CRITICAL (100) korunmaliydi!" severity error;

        -- FAZ 12: BTNC Reset ile Kilidin Acilmasi -> SAFE (001)
        sim_phase <= 12;
        btn_rst   <= '1';
        wait for 100 ns;
        btn_rst   <= '0';
        wait for STEP_TIME;
        assert state_code = "001" report "HATA Faz 12: Reset sonrasi SAFE (001) bekleniyordu!" severity error;

        -- FAZ 13: Sistem Kapatma (sw_en = 0) -> IDLE (000)
        sim_phase <= 13;
        sw_en     <= '0';
        wait for STEP_TIME;
        assert state_code = "000" report "HATA Faz 13: sw_en=0 iken IDLE (000) bekleniyordu!" severity error;

        report "TUM SIMULASYON TESTLERI BASARIYLA TAMAMLANDI!" severity note;
        wait;
    end process;
end Behavioral;