library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_pwm_gen is
end tb_pwm_gen;

architecture Sim of tb_pwm_gen is
    component pwm_gen
        Generic (
            CLK_DIV : integer := 64
        );
        Port (
            CLK_100MHz : in  STD_LOGIC;
            state_code : in  STD_LOGIC_VECTOR (2 downto 0);
            FAN_PWM    : out STD_LOGIC
        );
    end component;

    signal clk        : STD_LOGIC := '0';
    signal state_code : STD_LOGIC_VECTOR (2 downto 0) := "000";
    signal fan_pwm    : STD_LOGIC;

    constant CLK_PERIOD : time := 10 ns;
begin

    UUT : pwm_gen
        generic map (
            CLK_DIV => 1 -- Hizli simülasyon icin 1; gercek donanimda 64 (~1.53 kHz)
        )
        port map (
            CLK_100MHz => clk,
            state_code => state_code,
            FAN_PWM    => fan_pwm
        );

    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    stim_proc : process
        variable high_cnt : integer;
        procedure measure_duty (
            constant st       : in STD_LOGIC_VECTOR (2 downto 0);
            constant exp_high : in integer;
            constant label_s  : in string
        ) is
        begin
            state_code <= st;
            wait for CLK_PERIOD;
            high_cnt := 0;
            for i in 0 to 1023 loop
                wait until rising_edge(clk);
                wait for 1 ns;
                if fan_pwm = '1' then
                    high_cnt := high_cnt + 1;
                end if;
            end loop;
            assert high_cnt = exp_high
                report "FAIL PWM " & label_s & ": got " & integer'image(high_cnt) & "/1024"
                severity failure;
        end procedure;
    begin
        measure_duty("000", 0,    "IDLE");
        measure_duty("001", 0,    "SAFE");
        measure_duty("010", 512,  "WARM");
        measure_duty("011", 1023, "HOT");
        measure_duty("100", 0,    "CRITICAL");

        report "ALL PWM_GEN UNIT TESTS PASSED!" severity note;
        wait;
    end process;

end Sim;
