library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity seven_seg_ctrl is
    Port (
        CLK_100MHz  : in  STD_LOGIC;
        SW1_sync    : in  STD_LOGIC; -- 0: TEMP (XX°C), 1: HUM (XX H)
        active_temp : in  STD_LOGIC_VECTOR (7 downto 0);
        humidity    : in  STD_LOGIC_VECTOR (7 downto 0);
        state_code  : in  STD_LOGIC_VECTOR (2 downto 0);
        SEG         : out STD_LOGIC_VECTOR (6 downto 0); -- Active-LOW: SEG(0)=CA .. SEG(6)=CG
        AN          : out STD_LOGIC_VECTOR (3 downto 0)  -- Active-LOW: AN(0)=sag .. AN(3)=sol
    );
end seven_seg_ctrl;

architecture Behavioral of seven_seg_ctrl is
    signal refresh_cnt : unsigned(17 downto 0) := (others => '0');

    -- Kombinasyonel sinyaller (baslangic degeri atanmaz)
    signal disp_val    : STD_LOGIC_VECTOR (7 downto 0);
    signal bcd_tens    : unsigned(3 downto 0);
    signal bcd_ones    : unsigned(3 downto 0);
    signal cur_sel     : STD_LOGIC_VECTOR (1 downto 0);
    signal cur_digit   : unsigned(3 downto 0);
    signal digit_seg   : STD_LOGIC_VECTOR (6 downto 0);
begin

    -- 100 MHz / 2^18 ~= 381 Hz tam ekran yenileme sayaci
    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            refresh_cnt <= refresh_cnt + 1;
        end if;
    end process;

    cur_sel <= std_logic_vector(refresh_cnt(17 downto 16));

    -- SW1 Display Mode MUX: 0 = Sicaklik, 1 = Nem
    disp_val <= humidity when SW1_sync = '1' else active_temp;

    -- Kombinasyonel Binary-to-BCD (Double Dabble)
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

        bcd_tens <= bcd(7 downto 4);
        bcd_ones <= bcd(3 downto 0);
    end process;

    -- Rakamdan Active-LOW 7-segment koduna cozumleme (CG..CA)
    with cur_digit select
        digit_seg <= "1000000" when "0000", -- 0
                     "1111001" when "0001", -- 1
                     "0100100" when "0010", -- 2
                     "0110000" when "0011", -- 3
                     "0011001" when "0100", -- 4
                     "0010010" when "0101", -- 5
                     "0000010" when "0110", -- 6
                     "1111000" when "0111", -- 7
                     "0000000" when "1000", -- 8
                     "0010000" when "1001", -- 9
                     "1111111" when others;

    -- 4 Hane Zaman Paylasimli Tarama (Multiplexing)
    process(cur_sel, SW1_sync, bcd_tens, bcd_ones, digit_seg, state_code)
    begin
        AN        <= "1111";
        cur_digit <= (others => '0');
        SEG       <= "1111111";

        case cur_sel is
            when "11" => -- AN3 (En sol): Onlar basamagi
                AN        <= "0111";
                cur_digit <= bcd_tens;
                SEG       <= digit_seg;

            when "10" => -- AN2: Birler basamagi
                AN        <= "1011";
                cur_digit <= bcd_ones;
                SEG       <= digit_seg;

            when "01" => -- AN1: Derece isareti (°) veya bos
                AN <= "1101";
                if SW1_sync = '0' then
                    SEG <= "0011100"; -- °
                else
                    SEG <= "1111111"; -- bos
                end if;

            when others => -- AN0 (En sag): C veya H
                AN <= "1110";
                if SW1_sync = '0' then
                    SEG <= "1000110"; -- C
                else
                    SEG <= "0001001"; -- H
                end if;
        end case;
    end process;

end Behavioral;
