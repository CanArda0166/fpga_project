library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity temp_mux is
    Port (
        SW15_sync    : in  STD_LOGIC;
        live_temp    : in  STD_LOGIC_VECTOR (7 downto 0);
        SW14_9_sync  : in  STD_LOGIC_VECTOR (5 downto 0);
        active_temp  : out STD_LOGIC_VECTOR (7 downto 0)
    );
end temp_mux;

architecture Behavioral of temp_mux is
begin
    -- SW15 = 1 ise 6-bit test sicakligini 8-bite tamamla, 0 ise canli sensor verisini sec
    active_temp <= ("00" & SW14_9_sync) when SW15_sync = '1' else live_temp;
end Behavioral;