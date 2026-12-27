library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity dht11_fsm is
    Generic (
        CLK_HZ : integer := 100_000_000
    );
    Port (
        clk        : in    STD_LOGIC;                    -- 100 MHz
        dht_data   : inout STD_LOGIC;                    -- DHT11 1-Wire (JA1)
        temp_out   : out   STD_LOGIC_VECTOR(7 downto 0); -- 8-bit Sicaklik (C)
        hum_out    : out   STD_LOGIC_VECTOR(7 downto 0); -- 8-bit Nem (%)
        data_valid : out   STD_LOGIC                     -- Son okuma checksum gecerli mi
    );
end dht11_fsm;

architecture Behavioral of dht11_fsm is
    constant US      : integer := CLK_HZ / 1_000_000;
    constant T_WAIT  : integer := 2_000_000 * US; -- Okumalar arasi 2 sn
    constant T_START : integer :=    20_000 * US; -- 20 ms start darbesi (>= 18 ms)
    constant T_LIMIT : integer :=    10_000 * US; -- 10 ms zaman asimi (watchdog)
    constant T_ONE   : integer :=        50 * US; -- >50 us high ise bit = '1'

    -- 2 asamali giris senkronizatoru + 1 us parazit filtresi
    signal sync    : STD_LOGIC_VECTOR(1 downto 0) := "11";
    signal din     : STD_LOGIC := '1';
    signal din_old : STD_LOGIC := '1';
    signal fcnt    : integer range 0 to US := 0;
    signal rise    : STD_LOGIC;
    signal fall    : STD_LOGIC;

    -- DHT11 protokol FSM
    type state_t is (S_WAIT, S_START, S_READ, S_CHECK);
    signal state     : state_t := S_WAIT;
    signal timer     : integer range 0 to T_WAIT  := 0;
    signal high_cnt  : integer range 0 to T_LIMIT := 0;
    signal edges     : integer range 0 to 42      := 0;
    signal shift_reg : STD_LOGIC_VECTOR(39 downto 0) := (others => '0');

    -- Son gecerli veriyi koruyan yazmaclar (Holding Registers)
    signal temp_reg  : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal hum_reg   : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal valid_reg : STD_LOGIC := '0';
begin
    -- Yalnizca S_START durumunda hatti 0'a cek, diger durumlarda birak (High-Z)
    dht_data <= '0' when state = S_START else 'Z';

    -- Giris senkronizasyonu ve kenar yakalama
    process(clk)
    begin
        if rising_edge(clk) then
            sync <= sync(0) & dht_data;
            if sync(1) = din then
                fcnt <= 0;
            elsif fcnt >= US then
                din  <= sync(1);
                fcnt <= 0;
            else
                fcnt <= fcnt + 1;
            end if;
            din_old <= din;
        end if;
    end process;

    rise <= din and (not din_old);
    fall <= (not din) and din_old;

    -- Ana DHT11 FSM
    process(clk)
        variable sum : unsigned(7 downto 0);
    begin
        if rising_edge(clk) then
            if timer < T_WAIT then
                timer <= timer + 1;
            end if;

            case state is
                when S_WAIT =>
                    if timer >= T_WAIT then
                        state <= S_START;
                        timer <= 0;
                    end if;

                when S_START =>
                    if timer >= T_START then
                        state    <= S_READ;
                        timer    <= 0;
                        edges    <= 0;
                        high_cnt <= 0;
                    end if;

                when S_READ =>
                    if rise = '1' then
                        high_cnt <= 0;
                    elsif din = '1' and high_cnt < T_LIMIT then
                        high_cnt <= high_cnt + 1;
                    end if;

                    if fall = '1' then
                        edges <= edges + 1;
                        -- Ilk 2 dusen kenar handshake, sonraki 40 kenar veri biti
                        if edges >= 2 then
                            if high_cnt > T_ONE then
                                shift_reg <= shift_reg(38 downto 0) & '1';
                            else
                                shift_reg <= shift_reg(38 downto 0) & '0';
                            end if;
                        end if;

                        if edges = 41 then
                            state <= S_CHECK;
                            timer <= 0;
                        end if;
                    end if;

                    -- Watchdog zaman asimi (son gecerli temp/hum korunur)
                    if timer >= T_LIMIT then
                        state     <= S_WAIT;
                        timer     <= 0;
                        valid_reg <= '0';
                    end if;

                when S_CHECK =>
                    sum := unsigned(shift_reg(39 downto 32))
                         + unsigned(shift_reg(31 downto 24))
                         + unsigned(shift_reg(23 downto 16))
                         + unsigned(shift_reg(15 downto 8));

                    if sum = unsigned(shift_reg(7 downto 0)) then
                        hum_reg   <= shift_reg(39 downto 32);
                        temp_reg  <= shift_reg(23 downto 16);
                        valid_reg <= '1';
                    else
                        valid_reg <= '0';
                    end if;

                    state <= S_WAIT;
                    timer <= 0;
            end case;
        end if;
    end process;

    temp_out   <= temp_reg;
    hum_out    <= hum_reg;
    data_valid <= valid_reg;
end Behavioral;