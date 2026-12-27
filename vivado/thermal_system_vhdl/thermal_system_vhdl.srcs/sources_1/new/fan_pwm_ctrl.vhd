library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity fan_pwm_ctrl is
    Port (
        clk        : in  STD_LOGIC;                    -- 100 MHz
        state_code : in  STD_LOGIC_VECTOR(2 downto 0); -- FSM durumu (000..100)
        motor_in1  : out STD_LOGIC;                    -- L293D IN1A (PWM - JC3)
        motor_in2  : out STD_LOGIC                     -- L293D IN2A (Yon: sabit 0 - JC4)
    );
end fan_pwm_ctrl;

architecture Behavioral of fan_pwm_ctrl is
    constant ST_IDLE     : STD_LOGIC_VECTOR(2 downto 0) := "000";
    constant ST_SAFE     : STD_LOGIC_VECTOR(2 downto 0) := "001";
    constant ST_WARM     : STD_LOGIC_VECTOR(2 downto 0) := "010";
    constant ST_HOT      : STD_LOGIC_VECTOR(2 downto 0) := "011";
    constant ST_CRITICAL : STD_LOGIC_VECTOR(2 downto 0) := "100";

    -- 100 MHz / 100_000 = 1 kHz PWM frekansi
    constant PWM_MAX   : integer := 99_999;
    constant DUTY_WARM : integer := 65_000; -- %65 (Motor kalkmazsa 75_000 yapabilirsin)

    signal pwm_cnt : integer range 0 to PWM_MAX := 0;
begin
    -- Tek yonlu donus icin IN2A sabit 0
    motor_in2 <= '0';

    process(clk)
    begin
        if rising_edge(clk) then
            -- 1 kHz sayac
            if pwm_cnt = PWM_MAX then
                pwm_cnt <= 0;
            else
                pwm_cnt <= pwm_cnt + 1;
            end if;

            -- FSM durumuna gore PWM cikisi
            case state_code is
                when ST_WARM =>
                    if pwm_cnt < DUTY_WARM then
                        motor_in1 <= '1';
                    else
                        motor_in1 <= '0';
                    end if;

                when ST_HOT =>
                    motor_in1 <= '1'; -- %100 tam hiz

                when others =>
                    -- ST_IDLE, ST_SAFE ve ST_CRITICAL (SHUTDOWN): Motor kapali
                    motor_in1 <= '0';
            end case;
        end if;
    end process;
end Behavioral;