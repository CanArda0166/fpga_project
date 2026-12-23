library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pwm_gen is
    Generic (
        CLK_DIV : integer := 64 -- 100 MHz / (64 * 1024) ~= 1.53 kHz (L293D < 5 kHz limit)
    );
    Port (
        CLK_100MHz : in  STD_LOGIC;
        state_code : in  STD_LOGIC_VECTOR (2 downto 0);
        FAN_PWM    : out STD_LOGIC
    );
end pwm_gen;

architecture Behavioral of pwm_gen is
    signal div_cnt     : integer range 0 to CLK_DIV - 1 := 0;
    signal pwm_counter : unsigned(9 downto 0) := (others => '0');
    signal duty_thresh : unsigned(9 downto 0); -- Kombinasyonel: baslangic degeri atanmaz
begin
    -- Senkron on-bolucu (clock-enable) ve 10-bit serbest calisan sayac (~1.53 kHz PWM)
    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            if div_cnt = CLK_DIV - 1 then
                div_cnt     <= 0;
                pwm_counter <= pwm_counter + 1;
            else
                div_cnt <= div_cnt + 1;
            end if;
        end if;
    end process;

    -- Duruma gore Duty Cycle secimi (4-to-1 MUX)
    with state_code select
        duty_thresh <= to_unsigned(0, 10)    when "000", -- IDLE: %0
                       to_unsigned(0, 10)    when "001", -- SAFE: %0
                       to_unsigned(512, 10)  when "010", -- WARM: ~%50
                       to_unsigned(1023, 10) when "011", -- HOT: ~%100
                       to_unsigned(0, 10)    when "100", -- CRITICAL: %0
                       to_unsigned(0, 10)    when others;

    -- 10-bit Karsilastirici (Comparator)
    FAN_PWM <= '1' when (pwm_counter < duty_thresh) else '0';

end Behavioral;
