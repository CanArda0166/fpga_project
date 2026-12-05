library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity led_buzzer_ctrl is
    Port (
        CLK_100MHz : in  STD_LOGIC;
        state_code : in  STD_LOGIC_VECTOR (2 downto 0);
        LED_GREEN  : out STD_LOGIC;
        LED_YELLOW : out STD_LOGIC;
        LED_RED    : out STD_LOGIC;
        BUZZER     : out STD_LOGIC
    );
end led_buzzer_ctrl;

architecture Behavioral of led_buzzer_ctrl is
    -- 100 MHz saat icin bolucu sayaclar
    signal cnt_1hz   : integer range 0 to 49999999 := 0;
    signal clk_1hz   : STD_LOGIC := '0';

    signal cnt_4hz   : integer range 0 to 12499999 := 0;
    signal clk_4hz   : STD_LOGIC := '0';

    signal cnt_beep  : integer range 0 to 99999999 := 0;
    signal beep_sig  : STD_LOGIC := '0';
begin

    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            -- 1 Hz (0.5 sn ON, 0.5 sn OFF)
            if cnt_1hz = 49999999 then
                cnt_1hz <= 0;
                clk_1hz <= not clk_1hz;
            else
                cnt_1hz <= cnt_1hz + 1;
            end if;

            -- 4 Hz (0.125 sn ON, 0.125 sn OFF)
            if cnt_4hz = 12499999 then
                cnt_4hz <= 0;
                clk_4hz <= not clk_4hz;
            else
                cnt_4hz <= cnt_4hz + 1;
            end if;

            -- Periyodik Bip (1 saniyelik dongude 0.2 sn bip, 0.8 sn sessiz)
            if cnt_beep = 99999999 then
                cnt_beep <= 0;
            else
                cnt_beep <= cnt_beep + 1;
            end if;

            if cnt_beep < 20000000 then
                beep_sig <= '1';
            else
                beep_sig <= '0';
            end if;
        end if;
    end process;

    -- Cikis Yönlendirme (Output DEMUX)
    process(state_code, clk_1hz, clk_4hz, beep_sig)
    begin
        LED_GREEN  <= '0';
        LED_YELLOW <= '0';
        LED_RED    <= '0';
        BUZZER     <= '0';

        case state_code is
            when "000" => -- IDLE
                null;
            when "001" => -- SAFE
                LED_GREEN <= '1';
            when "010" => -- WARM
                LED_YELLOW <= clk_1hz;
            when "011" => -- HOT
                LED_RED <= clk_4hz;
                BUZZER  <= '1';
            when "100" => -- CRITICAL
                BUZZER <= beep_sig;
            when others =>
                null;
        end case;
    end process;

end Behavioral;