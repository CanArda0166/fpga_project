library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity input_sync is
    Port (
        clk            : in  STD_LOGIC;
        sw_en_in       : in  STD_LOGIC;                    -- SW0 (Sistem Enable)
        sw_mode_in     : in  STD_LOGIC;                    -- SW1 (LCD Modu - ileride kullanilacak)
        btn_rst_in     : in  STD_LOGIC;                    -- BTNC (Manuel Reset)
        sw_test_en_in  : in  STD_LOGIC;                    -- SW15 (Test Modu)
        sw_test_t_in   : in  STD_LOGIC_VECTOR(5 downto 0); -- SW14-SW9 (0-63 C)

        sw_en_out      : out STD_LOGIC;
        sw_mode_out    : out STD_LOGIC;
        btn_rst_out    : out STD_LOGIC;
        sw_test_en_out : out STD_LOGIC;
        sw_test_t_out  : out STD_LOGIC_VECTOR(5 downto 0)
    );
end input_sync;

architecture Behavioral of input_sync is
    signal s1_en, s2_en           : STD_LOGIC := '0';
    signal s1_mode, s2_mode       : STD_LOGIC := '0';
    signal s1_rst, s2_rst         : STD_LOGIC := '0';
    signal s1_test_en, s2_test_en : STD_LOGIC := '0';
    signal s1_test_t, s2_test_t   : STD_LOGIC_VECTOR(5 downto 0) := (others => '0');
begin
    process(clk)
    begin
        if rising_edge(clk) then
            -- 1. Asama FF
            s1_en      <= sw_en_in;
            s1_mode    <= sw_mode_in;
            s1_rst     <= btn_rst_in;
            s1_test_en <= sw_test_en_in;
            s1_test_t  <= sw_test_t_in;

            -- 2. Asama FF (Senkronize cikislar)
            s2_en      <= s1_en;
            s2_mode    <= s1_mode;
            s2_rst     <= s1_rst;
            s2_test_en <= s1_test_en;
            s2_test_t  <= s1_test_t;
        end if;
    end process;

    sw_en_out      <= s2_en;
    sw_mode_out    <= s2_mode;
    btn_rst_out    <= s2_rst;
    sw_test_en_out <= s2_test_en;
    sw_test_t_out  <= s2_test_t;
end Behavioral;