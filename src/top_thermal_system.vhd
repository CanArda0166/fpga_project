library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top_thermal_system is
    Port (
        clk        : in    STD_LOGIC;                    -- 100 MHz
        sw_en      : in    STD_LOGIC;                    -- SW2 (finalde SW0)
        sw_mode    : in    STD_LOGIC;                    -- SW4 (finalde SW1)
        btn_rst    : in    STD_LOGIC;                    -- BTNC
        sw_test_en : in    STD_LOGIC;                    -- SW15
        sw_test_t  : in    STD_LOGIC_VECTOR(5 downto 0); -- SW14-SW9
        dht_data   : inout STD_LOGIC;                    -- DHT11 DATA (JA1)
        led        : out   STD_LOGIC_VECTOR(2 downto 0); -- LD2-LD0: 3-bit FSM durumu
        led_valid  : out   STD_LOGIC;                    -- LD3: DHT11 veri gecerli
        led_green  : out   STD_LOGIC;                    -- Harici Yesil LED   (JA2)
        led_yellow : out   STD_LOGIC;                    -- Harici Sari LED    (JA3)
        led_red    : out   STD_LOGIC;                    -- Harici Kirmizi LED (JA4)
        buzzer     : out   STD_LOGIC;                    -- Aktif-0 Buzzer     (JA7)
        motor_in1  : out   STD_LOGIC;                    -- L293D IN1A (PWM)   (JC3)
        motor_in2  : out   STD_LOGIC;                    -- L293D IN2A (0)     (JC4)
        lcd_rs     : out   STD_LOGIC;                    -- LCD RS             (JC1)
        lcd_e      : out   STD_LOGIC;                    -- LCD E              (JC2)
        lcd_data   : out   STD_LOGIC_VECTOR(7 downto 0); -- LCD D0-D7          (JB)
        seg        : out   STD_LOGIC_VECTOR(6 downto 0); -- 7-segment (aktif 0)
        dp         : out   STD_LOGIC;
        an         : out   STD_LOGIC_VECTOR(3 downto 0)  -- aktif 0
    );
end top_thermal_system;

architecture Structural of top_thermal_system is
    signal sync_en      : STD_LOGIC;
    signal sync_mode    : STD_LOGIC;
    signal sync_rst     : STD_LOGIC;
    signal sync_test_en : STD_LOGIC;
    signal sync_test_t  : STD_LOGIC_VECTOR(5 downto 0);

    signal live_temp    : STD_LOGIC_VECTOR(7 downto 0);
    signal live_hum     : STD_LOGIC_VECTOR(7 downto 0);
    signal dht_valid    : STD_LOGIC;

    signal active_temp  : STD_LOGIC_VECTOR(7 downto 0);
    signal fsm_state    : STD_LOGIC_VECTOR(2 downto 0);
    signal lcd_val_ok   : STD_LOGIC;

    signal scan_cnt : unsigned(18 downto 0) := (others => '0');

    function seg_digit(n : integer range 0 to 9) return STD_LOGIC_VECTOR is
    begin
        case n is
            when 0 => return "1000000";
            when 1 => return "1111001";
            when 2 => return "0100100";
            when 3 => return "0110000";
            when 4 => return "0011001";
            when 5 => return "0010010";
            when 6 => return "0000010";
            when 7 => return "1111000";
            when 8 => return "0000000";
            when 9 => return "0010000";
            when others => return "0111111";
        end case;
    end function;
begin
    -- 1. Giris Senkronizatoru
    u_sync : entity work.input_sync
        port map (
            clk            => clk,
            sw_en_in       => sw_en,
            sw_mode_in     => sw_mode,
            btn_rst_in     => btn_rst,
            sw_test_en_in  => sw_test_en,
            sw_test_t_in   => sw_test_t,
            sw_en_out      => sync_en,
            sw_mode_out    => sync_mode,
            btn_rst_out    => sync_rst,
            sw_test_en_out => sync_test_en,
            sw_test_t_out  => sync_test_t
        );

    -- 2. DHT11 Protokol FSM
    u_dht11 : entity work.dht11_fsm
        port map (
            clk        => clk,
            dht_data   => dht_data,
            temp_out   => live_temp,
            hum_out    => live_hum,
            data_valid => dht_valid
        );

    -- 3. Sicaklik Kaynagi MUX (SW15=1: Test, SW15=0: Gercek DHT11)
    u_mux : entity work.temp_mux
        port map (
            sw_test_en  => sync_test_en,
            live_temp   => live_temp,
            test_temp   => sync_test_t,
            active_temp => active_temp
        );

    -- 4. Termal Kontrol FSM
    u_fsm : entity work.thermal_ctrl_fsm
        port map (
            clk         => clk,
            sw_en       => sync_en,
            btn_rst     => sync_rst,
            active_temp => active_temp,
            state_code  => fsm_state
        );

    -- 5. Harici LED ve Buzzer Kontrolcusu
    u_led_buz : entity work.led_buzzer_ctrl
        port map (
            clk        => clk,
            state_code => fsm_state,
            led_green  => led_green,
            led_yellow => led_yellow,
            led_red    => led_red,
            buzzer     => buzzer
        );

    -- 6. Fan Motor PWM Kontrolcusu (L293D)
    u_fan : entity work.fan_pwm_ctrl
        port map (
            clk        => clk,
            state_code => fsm_state,
            motor_in1  => motor_in1,
            motor_in2  => motor_in2
        );

    -- Test modunda sicaklik gosterilirken veri her zaman gecerli sayilir
    lcd_val_ok <= '1' when (sync_mode = '0' and sync_test_en = '1') else dht_valid;

    -- 7. 16x2 Paralel LCD Kontrolcusu
    u_lcd : entity work.lcd_controller
        port map (
            clk         => clk,
            rst         => sync_rst,
            sw_mode     => sync_mode,
            val_valid   => lcd_val_ok,
            active_temp => active_temp,
            live_hum    => live_hum,
            state_code  => fsm_state,
            lcd_rs      => lcd_rs,
            lcd_e       => lcd_e,
            lcd_data    => lcd_data
        );

    -- Kart uzeri durum LED'leri
    led       <= fsm_state;
    led_valid <= dht_valid;

    -- 7-Segment Yedek Ekran Tarama
    process(clk)
    begin
        if rising_edge(clk) then
            scan_cnt <= scan_cnt + 1;
        end if;
    end process;

    process(scan_cnt, sync_mode, active_temp, live_hum, fsm_state)
        variable disp_val : integer range 0 to 99;
        variable tens     : integer range 0 to 9;
        variable ones     : integer range 0 to 9;
        variable st_int   : integer range 0 to 7;
    begin
        if sync_mode = '1' then
            if to_integer(unsigned(live_hum)) > 99 then
                disp_val := 99;
            else
                disp_val := to_integer(unsigned(live_hum));
            end if;
        else
            if to_integer(unsigned(active_temp)) > 99 then
                disp_val := 99;
            else
                disp_val := to_integer(unsigned(active_temp));
            end if;
        end if;

        tens   := disp_val / 10;
        ones   := disp_val mod 10;
        st_int := to_integer(unsigned(fsm_state));

        case scan_cnt(18 downto 17) is
            when "11" =>
                an  <= "0111";
                seg <= seg_digit(tens);
            when "10" =>
                an  <= "1011";
                seg <= seg_digit(ones);
            when "01" =>
                an  <= "1101";
                if sync_mode = '1' then
                    seg <= "0101111"; -- 'r'
                else
                    seg <= "0111111"; -- '-'
                end if;
            when others =>
                an  <= "1110";
                if sync_mode = '1' then
                    seg <= "0001001"; -- 'H'
                else
                    seg <= seg_digit(st_int);
                end if;
        end case;
    end process;

    dp <= '1';
end Structural;