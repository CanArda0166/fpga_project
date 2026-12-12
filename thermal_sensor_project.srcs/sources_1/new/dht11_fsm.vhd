library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity dht11_fsm is
    Generic (
        CLK_PER_US     : integer := 100;     -- 100 MHz saat icin 1 us = 100 clock
        SAMPLE_WAIT_US : integer := 2000000; -- Okumalar arasi bekleme (2 sn)
        START_LOW_US   : integer := 18000;   -- Baslatma darbesi (18 ms)
        START_HIGH_US  : integer := 30;      -- Hatti birakma beklemesi (30 us)
        TIMEOUT_US     : integer := 200;     -- Watchdog zaman asimi (200 us)
        BIT_THRESH_US  : integer := 45       -- >45 us = '1', <=45 us = '0'
    );
    Port (
        CLK_100MHz : in    STD_LOGIC;
        RST        : in    STD_LOGIC;
        DHT11_DATA : inout STD_LOGIC;
        temp_out   : out   STD_LOGIC_VECTOR (7 downto 0);
        hum_out    : out   STD_LOGIC_VECTOR (7 downto 0);
        data_valid : out   STD_LOGIC;
        error_flag : out   STD_LOGIC
    );
end dht11_fsm;

architecture Behavioral of dht11_fsm is
    type dht_state_type is (
        S_WAIT_SAMPLE,
        S_START_LOW,
        S_START_HIGH,
        S_WAIT_RESP_LOW,
        S_RESP_LOW,
        S_RESP_HIGH,
        S_BIT_LOW,
        S_BIT_HIGH,
        S_CHECK_SUM,
        S_ERROR
    );

    -- Senkron durum ve veri kaydedicileri
    signal state         : dht_state_type := S_WAIT_SAMPLE;
    signal dht_drive_low : STD_LOGIC := '0';
    signal dht_ff1       : STD_LOGIC := '1';
    signal dht_ff2       : STD_LOGIC := '1';

    -- 1 us saat-etkinlestirme (clock-enable) ve zamanlayici sayaclari
    signal clk_cnt       : integer range 0 to CLK_PER_US - 1 := 0;
    signal us_tick       : STD_LOGIC := '0';
    signal us_cnt        : integer range 0 to 2500000 := 0;

    -- 40-bit SIPO kaydirma kaydedicisi ve bit sayaci
    signal shift_reg     : STD_LOGIC_VECTOR (39 downto 0) := (others => '0');
    signal bit_idx       : integer range 0 to 39 := 39;

    -- Gecerli veri tutma kaydedicileri (Holding Registers)
    signal temp_reg      : STD_LOGIC_VECTOR (7 downto 0) := (others => '0');
    signal hum_reg       : STD_LOGIC_VECTOR (7 downto 0) := (others => '0');
    signal valid_reg     : STD_LOGIC := '0';
    signal err_reg       : STD_LOGIC := '0';

    -- Kombinasyonel 8-bit checksum toplami (baslangic degeri atanmaz)
    signal checksum_calc : STD_LOGIC_VECTOR (7 downto 0);
begin

    -- Acik-kollektor (open-drain) tek hat surucu
    DHT11_DATA <= '0' when dht_drive_low = '1' else 'Z';

    -- Ilk 4 byte toplami (mod 256)
    checksum_calc <= std_logic_vector(
        unsigned(shift_reg(39 downto 32)) +
        unsigned(shift_reg(31 downto 24)) +
        unsigned(shift_reg(23 downto 16)) +
        unsigned(shift_reg(15 downto 8))
    );

    -- 2 asamali giris senkronizoru ve 1 us tick uretici
    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            if RST = '1' then
                dht_ff1 <= '1';
                dht_ff2 <= '1';
                clk_cnt <= 0;
                us_tick <= '0';
            else
                if DHT11_DATA = '0' or DHT11_DATA = 'L' then
                    dht_ff1 <= '0';
                else
                    dht_ff1 <= '1';
                end if;
                dht_ff2 <= dht_ff1;

                if clk_cnt = CLK_PER_US - 1 then
                    clk_cnt <= 0;
                    us_tick <= '1';
                else
                    clk_cnt <= clk_cnt + 1;
                    us_tick <= '0';
                end if;
            end if;
        end if;
    end process;

    -- DHT11 Protokol FSM
    process(CLK_100MHz)
    begin
        if rising_edge(CLK_100MHz) then
            if RST = '1' then
                state         <= S_WAIT_SAMPLE;
                dht_drive_low <= '0';
                us_cnt        <= 0;
                shift_reg     <= (others => '0');
                bit_idx       <= 39;
                temp_reg      <= (others => '0');
                hum_reg       <= (others => '0');
                valid_reg     <= '0';
                err_reg       <= '0';
            else
                case state is
                    when S_WAIT_SAMPLE =>
                        dht_drive_low <= '0';
                        if us_tick = '1' then
                            if us_cnt >= SAMPLE_WAIT_US - 1 then
                                us_cnt        <= 0;
                                dht_drive_low <= '1';
                                state         <= S_START_LOW;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_START_LOW =>
                        dht_drive_low <= '1';
                        if us_tick = '1' then
                            if us_cnt >= START_LOW_US - 1 then
                                us_cnt        <= 0;
                                dht_drive_low <= '0';
                                state         <= S_START_HIGH;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_START_HIGH =>
                        dht_drive_low <= '0';
                        if us_cnt >= 5 and dht_ff2 = '0' then
                            us_cnt <= 0;
                            state  <= S_RESP_LOW;
                        elsif us_tick = '1' then
                            if us_cnt >= START_HIGH_US - 1 then
                                us_cnt <= 0;
                                state  <= S_WAIT_RESP_LOW;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_WAIT_RESP_LOW =>
                        if dht_ff2 = '0' then
                            us_cnt <= 0;
                            state  <= S_RESP_LOW;
                        elsif us_tick = '1' then
                            if us_cnt >= TIMEOUT_US - 1 then
                                us_cnt <= 0;
                                state  <= S_ERROR;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_RESP_LOW =>
                        if dht_ff2 = '1' then
                            us_cnt <= 0;
                            state  <= S_RESP_HIGH;
                        elsif us_tick = '1' then
                            if us_cnt >= TIMEOUT_US - 1 then
                                us_cnt <= 0;
                                state  <= S_ERROR;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_RESP_HIGH =>
                        if dht_ff2 = '0' then
                            us_cnt    <= 0;
                            bit_idx   <= 39;
                            shift_reg <= (others => '0');
                            state     <= S_BIT_LOW;
                        elsif us_tick = '1' then
                            if us_cnt >= TIMEOUT_US - 1 then
                                us_cnt <= 0;
                                state  <= S_ERROR;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_BIT_LOW =>
                        if dht_ff2 = '1' then
                            us_cnt <= 0;
                            state  <= S_BIT_HIGH;
                        elsif us_tick = '1' then
                            if us_cnt >= TIMEOUT_US - 1 then
                                us_cnt <= 0;
                                state  <= S_ERROR;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_BIT_HIGH =>
                        if dht_ff2 = '0' then
                            if us_cnt > BIT_THRESH_US then
                                shift_reg <= shift_reg(38 downto 0) & '1';
                            else
                                shift_reg <= shift_reg(38 downto 0) & '0';
                            end if;
                            us_cnt <= 0;
                            if bit_idx = 0 then
                                state <= S_CHECK_SUM;
                            else
                                bit_idx <= bit_idx - 1;
                                state   <= S_BIT_LOW;
                            end if;
                        elsif us_tick = '1' then
                            if us_cnt >= TIMEOUT_US - 1 then
                                us_cnt <= 0;
                                state  <= S_ERROR;
                            else
                                us_cnt <= us_cnt + 1;
                            end if;
                        end if;

                    when S_CHECK_SUM =>
                        us_cnt <= 0;
                        if checksum_calc = shift_reg(7 downto 0) then
                            hum_reg   <= shift_reg(39 downto 32);
                            temp_reg  <= shift_reg(23 downto 16);
                            valid_reg <= '1';
                            err_reg   <= '0';
                        else
                            err_reg   <= '1';
                        end if;
                        state <= S_WAIT_SAMPLE;

                    when S_ERROR =>
                        dht_drive_low <= '0';
                        us_cnt        <= 0;
                        err_reg       <= '1';
                        state         <= S_WAIT_SAMPLE;

                    when others =>
                        dht_drive_low <= '0';
                        us_cnt        <= 0;
                        state         <= S_WAIT_SAMPLE;
                end case;
            end if;
        end if;
    end process;

    temp_out   <= temp_reg;
    hum_out    <= hum_reg;
    data_valid <= valid_reg;
    error_flag <= err_reg;

end Behavioral;
