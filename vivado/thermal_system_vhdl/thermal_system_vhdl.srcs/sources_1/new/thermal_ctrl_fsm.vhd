library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity thermal_ctrl_fsm is
    Port (
        clk         : in  STD_LOGIC;
        sw_en       : in  STD_LOGIC;                    -- SW0
        btn_rst     : in  STD_LOGIC;                    -- BTNC
        active_temp : in  STD_LOGIC_VECTOR(7 downto 0); -- 0-63+ C
        state_code  : out STD_LOGIC_VECTOR(2 downto 0)  -- 000..100
    );
end thermal_ctrl_fsm;

architecture Behavioral of thermal_ctrl_fsm is
    constant ST_IDLE     : STD_LOGIC_VECTOR(2 downto 0) := "000";
    constant ST_SAFE     : STD_LOGIC_VECTOR(2 downto 0) := "001";
    constant ST_WARM     : STD_LOGIC_VECTOR(2 downto 0) := "010";
    constant ST_HOT      : STD_LOGIC_VECTOR(2 downto 0) := "011";
    constant ST_CRITICAL : STD_LOGIC_VECTOR(2 downto 0) := "100";

    signal current_state : STD_LOGIC_VECTOR(2 downto 0) := ST_IDLE;
    signal next_state    : STD_LOGIC_VECTOR(2 downto 0);
begin
    -- 1. Surec: Senkron Durum Yazmaci
    process(clk)
    begin
        if rising_edge(clk) then
            if sw_en = '0' or btn_rst = '1' then
                current_state <= ST_IDLE;
            else
                current_state <= next_state;
            end if;
        end if;
    end process;

    -- 2. Surec: Kombinasyonel Sonraki Durum Mantigi (1 C Histerezisli)
    process(current_state, sw_en, btn_rst, active_temp)
        variable t_val : unsigned(7 downto 0);
    begin
        t_val      := unsigned(active_temp);
        next_state <= current_state;

        if sw_en = '0' or btn_rst = '1' then
            next_state <= ST_IDLE;
        else
            case current_state is
                when ST_IDLE =>
                    if t_val >= 45 then
                        next_state <= ST_CRITICAL;
                    elsif t_val >= 35 then
                        next_state <= ST_HOT;
                    elsif t_val > 30 then
                        next_state <= ST_WARM;
                    else
                        next_state <= ST_SAFE;
                    end if;

                when ST_SAFE =>
                    if t_val >= 45 then
                        next_state <= ST_CRITICAL;
                    elsif t_val >= 35 then
                        next_state <= ST_HOT;
                    elsif t_val > 30 then
                        next_state <= ST_WARM;
                    else
                        next_state <= ST_SAFE;
                    end if;

                when ST_WARM =>
                    if t_val >= 45 then
                        next_state <= ST_CRITICAL;
                    elsif t_val >= 35 then
                        next_state <= ST_HOT;
                    elsif t_val <= 29 then      -- 1 C Histerezis
                        next_state <= ST_SAFE;
                    else
                        next_state <= ST_WARM;
                    end if;

                when ST_HOT =>
                    if t_val >= 45 then
                        next_state <= ST_CRITICAL;
                    elsif t_val <= 29 then
                        next_state <= ST_SAFE;
                    elsif t_val <= 34 then      -- 1 C Histerezis
                        next_state <= ST_WARM;
                    else
                        next_state <= ST_HOT;
                    end if;

                when ST_CRITICAL =>
                    -- Kilitli (Latched): Sicaklik dusse bile BTNC veya SW0=0 olmadan cikmaz
                    next_state <= ST_CRITICAL;

                when others =>
                    -- Kullanilmayan kodlar (101, 110, 111) icin guvenli donus
                    next_state <= ST_IDLE;
            end case;
        end if;
    end process;

    -- Moore Cikisi
    state_code <= current_state;
end Behavioral;