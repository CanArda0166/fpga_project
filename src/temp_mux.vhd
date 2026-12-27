library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity temp_mux is
    Port (
        sw_test_en  : in  STD_LOGIC;                    -- SW15
        live_temp   : in  STD_LOGIC_VECTOR(7 downto 0); -- DHT11 sicakligi
        test_temp   : in  STD_LOGIC_VECTOR(5 downto 0); -- SW14-SW9 (0-63 C)
        active_temp : out STD_LOGIC_VECTOR(7 downto 0)  -- FSM'e giden aktif sicaklik
    );
end temp_mux;

architecture Behavioral of temp_mux is
begin
    active_temp <= ("00" & test_temp) when sw_test_en = '1' else live_temp;
end Behavioral;