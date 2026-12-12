library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd_controller is
    Generic (
        CLK_PER_US    : integer := 100;    -- 100 MHz saat icin 1 us = 100 clock
        POWERON_US    : integer := 40000;  -- HD44780 acilis beklemesi (40 ms)
        INIT_WAIT1_US : integer := 4500;   -- Ilk 0x38 sonrasi bekleme (4.5 ms)
        INIT_WAIT2_US : integer := 150;    -- Ikinci 0x38 sonrasi bekleme (150 us)
        CLEAR_US      : integer := 2000;   -- Clear Display 0x01 beklemesi (2 ms)
        CMD_US        : integer := 50;     -- Standart komut/veri beklemesi (50 us)
        E_PULSE_US    : integer := 2;      -- Enable darbe genisligi (2 us)
        REFRESH_US    : integer := 100000  -- Ekran yenileme periyodu (100 ms)
    );
    Port (
        CLK_100MHz  : in  STD_LOGIC;
        RST         : in  STD_LOGIC;
        SW1_sync    : in  STD_LOGIC; -- 0: TEMP (C), 1: HUM (%)
        active_temp : in  STD_LOGIC_VECTOR (7 downto 0);
        humidity    : in  STD_LOGIC_VECTOR (7 downto 0);
        state_code  : in  STD_LOGIC_VECTOR (2 downto 0);
        LCD_DATA    : out STD_LOGIC_VECTOR (7 downto 0);
        LCD_RS      : out STD_LOGIC;
        LCD_E       : out STD_LOGIC
    );
end lcd_controller;

architecture Behavioral of lcd_controller is
    type lcd_state_type is (
        S_POWERON,
        S_LOAD_INIT,
        S_LOAD_LINE1_CMD,
        S_LOAD_LINE1_CHAR,
        S_LOAD_LINE2_CMD,
        S_LOAD_LINE2_CHAR,
        S_STROBE_SETUP,
        S_STROBE_HIGH,
        S_STROBE_WAIT,
        S_REFRESH_WAIT
    );

    function char_to_slv(c : character) return STD_LOGIC_VECTOR is
    begin
        return std_logic_vector(to_unsigned(character'pos(c), 8));
    end function;

    -- 1 us saat-etkinlestirme sayaci
    signal clk_cnt         : integer range 0 to CLK_PER_US - 1 := 0;
    signal us_tick         : STD_LOGIC := '0';
    signal us_cnt          : integer range 0 to 200000 := 0;

    -- LCD FSM kaydedicileri
    signal state           : lcd_state_type := S_POWERON;
    signal next_after_wait : lcd_state_type := S_LOAD_INIT;
    signal init_idx        : integer range 0 to 5 := 0;
    signal char_idx        : integer range 0 to 15 := 0;
    signal wait_target     : integer range 1 to 10000 := 1;

    -- Cikis kaydedicileri
    signal lcd_data_reg    : STD_LOGIC_VECTOR (7 downto 0) := (others => '0');
    signal lcd_rs_reg      : STD_LOGIC := '0';
    signal lcd_e_reg       : STD_LOGIC := '0';

    -- Kombinasyonel sinyaller (baslangic degeri atanmaz)
    signal disp_val        : STD_LOGIC_VECTOR (7 downto 0);
    signal ascii_tens      : STD_LOGIC_VECTOR (7 downto 0);
    signal ascii_ones      : STD_LOGIC_VECTOR (7 downto 0);
    signal line1_char      : STD_LOGIC_VECTOR (7 downto 0);
    signal line2_char      : STD_LOGIC_VECTOR (7 downto 0);
begin

    -- 2-to-1 Display Mode MUX: SW1 = 1 ise nem, 0 ise sicaklik
    disp_val <= humidity when SW1_sync = '1' else active_temp;

    -- Binary-to-BCD (Double Dabble) + 0x30 ASCII donusumu
    process(disp_val)
        variable bcd : unsigned(11 downto 0);
    begin
        bcd := (others => '0');
        for i in 7 downto 0 loop
            if bcd(3 downto 0) > 4 then
                bcd(3 downto 0) := bcd(3 downto 0) + 3;
            end if;
            if bcd(7 downto 4) > 4 then
                bcd(7 downto 4) := bcd(7 downto 4) + 3;
            end if;
            if bcd(11 downto 8) > 4 then
                bcd(11 downto 8) := bcd(11 downto 8) + 3;
            end if;
            bcd := bcd(10 downto 0) & disp_val(i);
        end loop;

        ascii_tens <= std_logic_vector(resize(bcd(7 downto 4), 8) + x"30");
        ascii_ones <= std_logic_vector(resize(bcd(3 downto 0), 8) + x"30");
    end process;

    -- Satir 1 Karakter Uretici (16 karakter): "TEMP: XX C      " veya "HUM: XX %       "
    process(SW1_sync, char_idx, ascii_tens, ascii_ones)
    begin
        if SW1_sync = '0' then
            case char_idx is
                when 0  => line1_char <= char_to_slv('T');
                when 1  => line1_char <= char_to_slv('E');
                when 2  => line1_char <= char_to_slv('M');
                when 3  => line1_char <= char_to_slv('P');
                when 4  => line1_char <= char_to_slv(':');
                when 5  => line1_char <= char_to_slv(' ');
                when 6  => line1_char <= ascii_tens;
                when 7  => line1_char <= ascii_ones;
                when 8  => line1_char <= char_to_slv(' ');
                when 9  => line1_char <= char_to_slv('C');
                when others => line1_char <= char_to_slv(' ');
            end case;
        else
            case char_idx is
                when 0  => line1_char <= char_to_slv('H');
                when 1  => line1_char <= char_to_slv('U');
                when 2  => line1_char <= char_to_slv('M');
                when 3  => line1_char <= char_to_slv(':');
                when 4  => line1_char <= char_to_slv(' ');
                when 5  => line1_char <= ascii_tens;
                when 6  => line1_char <= ascii_ones;
                when 7  => line1_char <= char_to_slv(' ');
                when 8  => line1_char <= char_to_slv('%');
                when others => line1_char <= char_to_slv(' ');
            end case;
        end if;
    end process;

    -- Satir 2 Karakter Uretici (16 karakter)
    process(state_code, char_idx)
        constant MSG_IDLE     : string(1 to 16) := "FAN: OFF (IDLE) ";
        constant MSG_SAFE     : string(1 to 16) := "FAN: OFF        ";
        constant MSG_WARM     : string(1 to 16) := "FAN: SLOW       ";
        constant MSG_HOT      : string(1 to 16) := "FAN: FAST       ";
        constant MSG_CRITICAL : string(1 to 16) := "SHUTDOWN!       ";
    begin
        case state_code is
            when "000" =>
                line2_char <= char_to_slv(MSG_IDLE(char_idx + 1));
            when "001" =>
                line2_char <= char_to_slv(MSG_SAFE(char_idx + 1));
            when "010" =>
                line2_char <= char_to_slv(MSG_WARM(char_idx + 1));
            when "011" =>
                line2_char <= char_to_slv(MSG_HOT(char_idx + 1));
            when "100" =>
                line2_char <= char_to_slv(MSG_CRITICAL(char_idx + 1));
            when others =>
                line2_char <= char_to_slv(MSG_IDLE(char_idx + 1));
        end case;
    end process;

    -- 1 us clock-enable uretici
    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            if RST = '1' then
                clk_cnt <= 0;
                us_tick <= '0';
            else
                if clk_cnt = CLK_PER_US - 1 then
                    clk_cnt <= 0;
                    us_tick <= '1';
                else
                    clk_cnt <= clk_cnt + 1;
                    us_tick <= '0';
                end if;
            end if;
        end if;
    end process;

    -- HD44780 Baslatma ve Periyodik Yenileme FSM
    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            if RST = '1' then
                state           <= S_POWERON;
                next_after_wait <= S_LOAD_INIT;
                us_cnt          <= 0;
                init_idx        <= 0;
                char_idx        <= 0;
                wait_target     <= 1;
                lcd_data_reg    <= (others => '0');
                lcd_rs_reg      <= '0';
                lcd_e_reg       <= '0';
            else
                case state is
                    when S_POWERON =>
                        lcd_e_reg  <= '0';
                        lcd_rs_reg <= '0';
                        if us_tick = '1' then
                            if us_cnt >= POWERON_US - 1 then
                                us_cnt   <= 0;
                                init_idx <= 0;
                                state    <= S_LOAD_INIT;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_LOAD_INIT =>
                        lcd_rs_reg <= '0';
                        lcd_e_reg  <= '0';
                        us_cnt     <= 0;
                        case init_idx is
                            when 0 =>
                                lcd_data_reg <= x"38"; -- Function Set: 8-bit, 2-line
                                wait_target  <= INIT_WAIT1_US;
                            when 1 =>
                                lcd_data_reg <= x"38";
                                wait_target  <= INIT_WAIT2_US;
                            when 2 =>
                                lcd_data_reg <= x"38";
                                wait_target  <= CMD_US;
                            when 3 =>
                                lcd_data_reg <= x"0C"; -- Display ON, Cursor OFF
                                wait_target  <= CMD_US;
                            when 4 =>
                                lcd_data_reg <= x"06"; -- Entry Mode: Increment
                                wait_target  <= CMD_US;
                            when 5 =>
                                lcd_data_reg <= x"01"; -- Clear Display
                                wait_target  <= CLEAR_US;
                        end case;

                        if init_idx = 5 then
                            next_after_wait <= S_LOAD_LINE1_CMD;
                        else
                            init_idx        <= init_idx + 1;
                            next_after_wait <= S_LOAD_INIT;
                        end if;
                        state <= S_STROBE_SETUP;

                    when S_LOAD_LINE1_CMD =>
                        lcd_rs_reg      <= '0';
                        lcd_e_reg       <= '0';
                        lcd_data_reg    <= x"80"; -- Satir 1 baslangic adresi
                        wait_target     <= CMD_US;
                        char_idx        <= 0;
                        us_cnt          <= 0;
                        next_after_wait <= S_LOAD_LINE1_CHAR;
                        state           <= S_STROBE_SETUP;

                    when S_LOAD_LINE1_CHAR =>
                        lcd_rs_reg   <= '1';
                        lcd_e_reg    <= '0';
                        lcd_data_reg <= line1_char;
                        wait_target  <= CMD_US;
                        us_cnt       <= 0;
                        if char_idx = 15 then
                            next_after_wait <= S_LOAD_LINE2_CMD;
                        else
                            char_idx        <= char_idx + 1;
                            next_after_wait <= S_LOAD_LINE1_CHAR;
                        end if;
                        state <= S_STROBE_SETUP;

                    when S_LOAD_LINE2_CMD =>
                        lcd_rs_reg      <= '0';
                        lcd_e_reg       <= '0';
                        lcd_data_reg    <= x"C0"; -- Satir 2 baslangic adresi
                        wait_target     <= CMD_US;
                        char_idx        <= 0;
                        us_cnt          <= 0;
                        next_after_wait <= S_LOAD_LINE2_CHAR;
                        state           <= S_STROBE_SETUP;

                    when S_LOAD_LINE2_CHAR =>
                        lcd_rs_reg   <= '1';
                        lcd_e_reg    <= '0';
                        lcd_data_reg <= line2_char;
                        wait_target  <= CMD_US;
                        us_cnt       <= 0;
                        if char_idx = 15 then
                            next_after_wait <= S_REFRESH_WAIT;
                        else
                            char_idx        <= char_idx + 1;
                            next_after_wait <= S_LOAD_LINE2_CHAR;
                        end if;
                        state <= S_STROBE_SETUP;

                    when S_STROBE_SETUP =>
                        lcd_e_reg <= '0';
                        if us_tick = '1' then
                            us_cnt    <= 0;
                            lcd_e_reg <= '1';
                            state     <= S_STROBE_HIGH;
                        end if;

                    when S_STROBE_HIGH =>
                        lcd_e_reg <= '1';
                        if us_tick = '1' then
                            if us_cnt >= E_PULSE_US - 1 then
                                us_cnt    <= 0;
                                lcd_e_reg <= '0';
                                state     <= S_STROBE_WAIT;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_STROBE_WAIT =>
                        lcd_e_reg <= '0';
                        if us_tick = '1' then
                            if us_cnt >= wait_target - 1 then
                                us_cnt <= 0;
                                state  <= next_after_wait;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_REFRESH_WAIT =>
                        lcd_e_reg  <= '0';
                        lcd_rs_reg <= '0';
                        if us_tick = '1' then
                            if us_cnt >= REFRESH_US - 1 then
                                us_cnt <= 0;
                                state  <= S_LOAD_LINE1_CMD;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when others =>
                        state <= S_POWERON;
                end case;
            end if;
        end if;
    end process;

    LCD_DATA <= lcd_data_reg;
    LCD_RS   <= lcd_rs_reg;
    LCD_E    <= lcd_e_reg;

end Behavioral;
