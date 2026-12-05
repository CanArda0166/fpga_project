library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity input_sync is
    Port (
        CLK_100MHz  : in  STD_LOGIC;
        SW0_in      : in  STD_LOGIC;
        SW1_in      : in  STD_LOGIC;
        BTNC_in     : in  STD_LOGIC;
        SW15_in     : in  STD_LOGIC;
        SW14_9_in   : in  STD_LOGIC_VECTOR (5 downto 0);
        -- Senkronize Edilmis Cikislar
        SW0_sync    : out STD_LOGIC;
        SW1_sync    : out STD_LOGIC;
        BTNC_sync   : out STD_LOGIC;
        SW15_sync   : out STD_LOGIC;
        SW14_9_sync : out STD_LOGIC_VECTOR (5 downto 0)
    );
end input_sync;

architecture Behavioral of input_sync is
    -- 1. ve 2. asama D Flip-Flop kaydedicileri
    signal sw0_ff1, sw0_ff2       : STD_LOGIC := '0';
    signal sw1_ff1, sw1_ff2       : STD_LOGIC := '0';
    signal btnc_ff1, btnc_ff2     : STD_LOGIC := '0';
    signal sw15_ff1, sw15_ff2     : STD_LOGIC := '0';
    signal sw14_9_ff1, sw14_9_ff2 : STD_LOGIC_VECTOR (5 downto 0) := (others => '0');
begin

    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            -- 1. Asama: Asenkron girisi yakala
            sw0_ff1    <= SW0_in;
            sw1_ff1    <= SW1_in;
            btnc_ff1   <= BTNC_in;
            sw15_ff1   <= SW15_in;
            sw14_9_ff1 <= SW14_9_in;

            -- 2. Asama: Kararli hale getirip sisteme aktar
            sw0_ff2    <= sw0_ff1;
            sw1_ff2    <= sw1_ff1;
            btnc_ff2   <= btnc_ff1;
            sw15_ff2   <= sw15_ff1;
            sw14_9_ff2 <= sw14_9_ff1;
        end if;
    end process;

    SW0_sync    <= sw0_ff2;
    SW1_sync    <= sw1_ff2;
    BTNC_sync   <= btnc_ff2;
    SW15_sync   <= sw15_ff2;
    SW14_9_sync <= sw14_9_ff2;

end Behavioral;