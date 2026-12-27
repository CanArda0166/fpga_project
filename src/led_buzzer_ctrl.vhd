library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity led_buzzer_ctrl is
    Port (
        clk        : in  STD_LOGIC;                    -- 100 MHz
        state_code : in  STD_LOGIC_VECTOR(2 downto 0); -- FSM durumu (000..100)
        led_green  : out STD_LOGIC;
        led_yellow : out STD_LOGIC;
        led_red    : out STD_LOGIC;
        buzzer     : out STD_LOGIC                     -- Aktif-0 (0: Oter, 1: Susar)
    );
end led_buzzer_ctrl;

architecture Behavioral of led_buzzer_ctrl is
    constant ST_IDLE     : STD_LOGIC_VECTOR(2 downto 0) := "000";
    constant ST_SAFE     : STD_LOGIC_VECTOR(2 downto 0) := "001";
    constant ST_WARM     : STD_LOGIC_VECTOR(2 downto 0) := "010";
    constant ST_HOT      : STD_LOGIC_VECTOR(2 downto 0) := "011";
    constant ST_CRITICAL : STD_LOGIC_VECTOR(2 downto 0) := "100";

    signal cnt_1hz : integer range 0 to 49_999_999 := 0; -- 1 Hz (0.5 s acik / 0.5 s kapali)
    signal cnt_4hz : integer range 0 to 12_499_999 := 0; -- 4 Hz (0.125 s acik / 0.125 s kapali)
    signal clk_1hz : STD_LOGIC := '0';
    signal clk_4hz : STD_LOGIC := '0';
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if cnt_1hz = 49_999_999 then
                cnt_1hz <= 0;
                clk_1hz <= not clk_1hz;
            else
                cnt_1hz <= cnt_1hz + 1;
            end if;

            if cnt_4hz = 12_499_999 then
                cnt_4hz <= 0;
                clk_4hz <= not clk_4hz;
            else
                cnt_4hz <= cnt_4hz + 1;
            end if;
        end if;
    end process;

    process(state_code, clk_1hz, clk_4hz)
    begin
        led_green  <= '0';
        led_yellow <= '0';
        led_red    <= '0';
        buzzer     <= '1'; -- Varsayilan: SUS (Aktif-0 oldugu icin '1')

        case state_code is
            when ST_SAFE =>
                led_green <= '1';

            when ST_WARM =>
                led_yellow <= clk_1hz;

            when ST_HOT =>
                led_red <= clk_4hz;
                buzzer  <= '0';           -- Surekli temiz ses

            when ST_CRITICAL =>
                buzzer  <= not clk_1hz;   -- 0.5 sn bip / 0.5 sn sessiz

            when others =>
                null;
        end case;
    end process;
end Behavioral;