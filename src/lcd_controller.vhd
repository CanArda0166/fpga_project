library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd_controller is
    Port (
        clk         : in  STD_LOGIC;                    -- 100 MHz
        rst         : in  STD_LOGIC;                    -- BTNC (LCD init yeniler)
        sw_mode     : in  STD_LOGIC;                    -- 0: TEMP, 1: HUM
        val_valid   : in  STD_LOGIC;                    -- 0 ise "--" gosterir
        active_temp : in  STD_LOGIC_VECTOR(7 downto 0); -- 8-bit Sicaklik
        live_hum    : in  STD_LOGIC_VECTOR(7 downto 0); -- 8-bit Nem
        state_code  : in  STD_LOGIC_VECTOR(2 downto 0); -- FSM durumu (000..100)
        lcd_rs      : out STD_LOGIC;                    -- JC1
        lcd_e       : out STD_LOGIC;                    -- JC2
        lcd_data    : out STD_LOGIC_VECTOR(7 downto 0)  -- JB (D0-D7)
    );
end lcd_controller;

architecture Behavioral of lcd_controller is
    constant ST_IDLE     : STD_LOGIC_VECTOR(2 downto 0) := "000";
    constant ST_SAFE     : STD_LOGIC_VECTOR(2 downto 0) := "001";
    constant ST_WARM     : STD_LOGIC_VECTOR(2 downto 0) := "010";
    constant ST_HOT      : STD_LOGIC_VECTOR(2 downto 0) := "011";
    constant ST_CRITICAL : STD_LOGIC_VECTOR(2 downto 0) := "100";

    -- Her adim 2 ms (100 MHz'de 200.000 clock)
    constant STEP_MAX : integer := 199_999;
    signal lcd_cnt    : integer range 0 to STEP_MAX := 0;
    signal lcd_idx    : integer range 0 to 67       := 0;

    -- 8-bit Binary -> 2 hane BCD (Double Dabble algoritmasi, 0-99 sinirli)
    function bin_to_bcd(bin : STD_LOGIC_VECTOR(7 downto 0)) return STD_LOGIC_VECTOR is
        variable shift : unsigned(15 downto 0) := (others => '0');
    begin
        if unsigned(bin) > 99 then
            shift(7 downto 0) := to_unsigned(99, 8);
        else
            shift(7 downto 0) := unsigned(bin);
        end if;

        for i in 0 to 7 loop
            if shift(11 downto 8) >= 5 then
                shift(11 downto 8) := shift(11 downto 8) + 3;
            end if;
            if shift(15 downto 12) >= 5 then
                shift(15 downto 12) := shift(15 downto 12) + 3;
            end if;
            shift := shift_left(shift, 1);
        end loop;
        return std_logic_vector(shift(15 downto 8)); -- (7 downto 4): onlar, (3 downto 0): birler
    end function;

    function char_to_slv(c : character) return STD_LOGIC_VECTOR is
    begin
        return std_logic_vector(to_unsigned(character'pos(c), 8));
    end function;

    signal disp_val   : STD_LOGIC_VECTOR(7 downto 0);
    signal bcd_digits : STD_LOGIC_VECTOR(7 downto 0);
    signal tens_ascii : STD_LOGIC_VECTOR(7 downto 0);
    signal ones_ascii : STD_LOGIC_VECTOR(7 downto 0);

    signal line2_str  : string(1 to 16);
begin
    -- 2-to-1 Display Mode MUX (SW_MODE)
    disp_val   <= live_hum when sw_mode = '1' else active_temp;
    bcd_digits <= bin_to_bcd(disp_val);

    -- BCD + 0x30 ofseti ile ASCII rakamlar (veri gecersizse '-')
    tens_ascii <= (x"3" & bcd_digits(7 downto 4)) when val_valid = '1' else char_to_slv('-');
    ones_ascii <= (x"3" & bcd_digits(3 downto 0)) when val_valid = '1' else char_to_slv('-');

    -- 2. Satir metni (Tam 16 karakter)
    with state_code select
        line2_str <= "FAN: OFF (IDLE) " when ST_IDLE,
                     "FAN: OFF        " when ST_SAFE,
                     "FAN: SLOW       " when ST_WARM,
                     "FAN: FAST       " when ST_HOT,
                     "SHUTDOWN!       " when ST_CRITICAL,
                     "FAN: OFF (IDLE) " when others;

    -- HD44780 Baslatma ve Periyodik Yenileme FSM
    process(clk)
        variable col : integer range 0 to 15;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                lcd_cnt  <= 0;
                lcd_idx  <= 0;
                lcd_e    <= '0';
                lcd_rs   <= '0';
                lcd_data <= (others => '0');
            else
                -- Adim sayaci
                if lcd_cnt = STEP_MAX then
                    lcd_cnt <= 0;
                    if lcd_idx = 67 then
                        lcd_idx <= 34; -- Init sonrasi sadece 1. ve 2. satiri yenile
                    else
                        lcd_idx <= lcd_idx + 1;
                    end if;
                else
                    lcd_cnt <= lcd_cnt + 1;
                end if;

                -- Bekleme adimlarinda E=0, komut/veri adimlarinda 50 us E darbesi
                if (lcd_idx < 25) or (lcd_idx = 26) or (lcd_idx = 27) or (lcd_idx = 33) then
                    lcd_e <= '0';
                elsif (lcd_cnt >= 2_000) and (lcd_cnt < 7_000) then
                    lcd_e <= '1';
                else
                    lcd_e <= '0';
                end if;

                -- Komut ve karakter secimi
                case lcd_idx is
                    -- 0..24: 50 ms acilis beklemesi
                    -- HD44780 8-bit guvenli baslatma dizisi
                    when 25 => lcd_rs <= '0'; lcd_data <= x"38"; -- Function Set #1
                    -- 26..27: 4 ms bekleme
                    when 28 => lcd_rs <= '0'; lcd_data <= x"38"; -- Function Set #2
                    when 29 => lcd_rs <= '0'; lcd_data <= x"38"; -- Function Set #3 (8-bit, 2 satir)
                    when 30 => lcd_rs <= '0'; lcd_data <= x"0C"; -- Display ON, Cursor OFF
                    when 31 => lcd_rs <= '0'; lcd_data <= x"06"; -- Entry Mode (saga ilerle)
                    when 32 => lcd_rs <= '0'; lcd_data <= x"01"; -- Clear Display
                    -- 33: Clear Display sonrasi 2 ms bekleme

                    -- 1. Satir baslangic adresi
                    when 34 => lcd_rs <= '0'; lcd_data <= x"80";

                    -- 1. Satir: "TEMP: XX C      " veya "HUM:  XX %      "
                    when 35 to 50 =>
                        lcd_rs <= '1';
                        col    := lcd_idx - 35;
                        if sw_mode = '0' then
                            case col is
                                when 0      => lcd_data <= char_to_slv('T');
                                when 1      => lcd_data <= char_to_slv('E');
                                when 2      => lcd_data <= char_to_slv('M');
                                when 3      => lcd_data <= char_to_slv('P');
                                when 4      => lcd_data <= char_to_slv(':');
                                when 5      => lcd_data <= char_to_slv(' ');
                                when 6      => lcd_data <= tens_ascii;
                                when 7      => lcd_data <= ones_ascii;
                                when 8      => lcd_data <= char_to_slv(' ');
                                when 9      => lcd_data <= char_to_slv('C');
                                when others => lcd_data <= char_to_slv(' ');
                            end case;
                        else
                            case col is
                                when 0      => lcd_data <= char_to_slv('H');
                                when 1      => lcd_data <= char_to_slv('U');
                                when 2      => lcd_data <= char_to_slv('M');
                                when 3      => lcd_data <= char_to_slv(':');
                                when 4      => lcd_data <= char_to_slv(' ');
                                when 5      => lcd_data <= char_to_slv(' ');
                                when 6      => lcd_data <= tens_ascii;
                                when 7      => lcd_data <= ones_ascii;
                                when 8      => lcd_data <= char_to_slv(' ');
                                when 9      => lcd_data <= char_to_slv('%');
                                when others => lcd_data <= char_to_slv(' ');
                            end case;
                        end if;

                    -- 2. Satir baslangic adresi
                    when 51 => lcd_rs <= '0'; lcd_data <= x"C0";

                    -- 2. Satir: FSM durum metni
                    when 52 to 67 =>
                        lcd_rs   <= '1';
                        col      := lcd_idx - 52;
                        lcd_data <= char_to_slv(line2_str(col + 1));

                    when others =>
                        lcd_rs   <= '0';
                        lcd_data <= x"00";
                end case;
            end if;
        end if;
    end process;
end Behavioral;