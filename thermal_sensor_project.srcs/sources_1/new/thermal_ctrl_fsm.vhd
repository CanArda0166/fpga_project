library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity thermal_ctrl_fsm is
    Port (
        CLK_100MHz  : in  STD_LOGIC;
        SW0_sync    : in  STD_LOGIC;
        BTNC_sync   : in  STD_LOGIC;
        active_temp : in  STD_LOGIC_VECTOR (7 downto 0);
        state_code  : out STD_LOGIC_VECTOR (2 downto 0)
    );
end thermal_ctrl_fsm;

architecture Behavioral of thermal_ctrl_fsm is
    type state_type is (IDLE, SAFE, WARM, HOT, CRITICAL);
    signal current_state : state_type := IDLE;
    signal next_state    : state_type;
    signal temp_val : integer range 0 to 255;
begin
    temp_val <= to_integer(unsigned(active_temp));

    -- 1. Surec: Senkron Durum Kaydedicisi
    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            if SW0_sync = '0' or BTNC_sync = '1' then
                current_state <= IDLE;
            else
                current_state <= next_state;
            end if;
        end if;
    end process;

    -- 2. Surec: Kombinasyonel Sonraki Durum Mantigi (1 C Histerezis ve CRITICAL Kilidi)
    process(current_state, temp_val, SW0_sync, BTNC_sync)
    begin
        next_state <= current_state;

        if SW0_sync = '0' or BTNC_sync = '1' then
            next_state <= IDLE;
        else
            case current_state is
                when IDLE =>
                    if temp_val >= 45 then
                        next_state <= CRITICAL;
                    elsif temp_val >= 35 then
                        next_state <= HOT;
                    elsif temp_val > 30 then
                        next_state <= WARM;
                    else
                        next_state <= SAFE;
                    end if;

                when SAFE =>
                    if temp_val >= 45 then
                        next_state <= CRITICAL;
                    elsif temp_val >= 35 then
                        next_state <= HOT;
                    elsif temp_val > 30 then
                        next_state <= WARM;
                    else
                        next_state <= SAFE;
                    end if;

                when WARM =>
                    if temp_val >= 45 then
                        next_state <= CRITICAL;
                    elsif temp_val >= 35 then
                        next_state <= HOT;
                    elsif temp_val <= 29 then -- 1 C Histerezis
                        next_state <= SAFE;
                    else
                        next_state <= WARM;
                    end if;

                when HOT =>
                    if temp_val >= 45 then
                        next_state <= CRITICAL;
                    elsif temp_val <= 29 then
                        next_state <= SAFE;
                    elsif temp_val <= 34 then -- 1 C Histerezis
                        next_state <= WARM;
                    else
                        next_state <= HOT;
                    end if;

                when CRITICAL =>
                    -- BTNC = 1 veya SW0 = 0 gelene kadar kilitli kalir
                    next_state <= CRITICAL;

                when others =>
                    next_state <= IDLE;
            end case;
        end if;
    end process;

    -- Moore Durum Kodlamasi
    with current_state select
        state_code <= "000" when IDLE,
                      "001" when SAFE,
                      "010" when WARM,
                      "011" when HOT,
                      "100" when CRITICAL,
                      "000" when others;

end Behavioral;