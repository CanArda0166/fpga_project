library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_dht11_fsm is
end tb_dht11_fsm;

architecture Sim of tb_dht11_fsm is
    component dht11_fsm
        Generic (
            CLK_PER_US     : integer := 100;
            SAMPLE_WAIT_US : integer := 2000000;
            START_LOW_US   : integer := 18000;
            START_HIGH_US  : integer := 30;
            TIMEOUT_US     : integer := 200;
            BIT_THRESH_US  : integer := 45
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
    end component;

    signal clk        : STD_LOGIC := '0';
    signal rst        : STD_LOGIC := '1';
    signal dht_line   : STD_LOGIC := 'Z';
    signal temp_out   : STD_LOGIC_VECTOR (7 downto 0);
    signal hum_out    : STD_LOGIC_VECTOR (7 downto 0);
    signal data_valid : STD_LOGIC;
    signal error_flag : STD_LOGIC;

    constant CLK_PERIOD : time := 10 ns;

    procedure send_dht11_frame (
        signal line    : inout STD_LOGIC;
        constant frame : in    STD_LOGIC_VECTOR (39 downto 0)
    ) is
    begin
        -- FPGA'nin baslatma darbesini bekle
        wait until line = '0';
        wait until line /= '0';
        wait for 25 us;

        -- DHT11 el sikisma cevabi: 80 us low + 80 us high
        line <= '0';
        wait for 80 us;
        line <= 'Z';
        wait for 80 us;

        -- 40-bit seri veri gonderimi (MSB ilk)
        for i in 39 downto 0 loop
            line <= '0';
            wait for 50 us;
            line <= 'Z';
            if frame(i) = '1' then
                wait for 70 us;
            else
                wait for 27 us;
            end if;
        end loop;

        -- Bitis darbesi
        line <= '0';
        wait for 50 us;
        line <= 'Z';
    end procedure;

begin
    -- Acik-kollektor hat icin zayif pull-up direnci modeli
    dht_line <= 'H';

    UUT : dht11_fsm
        generic map (
            CLK_PER_US     => 100,
            SAMPLE_WAIT_US => 50,  -- Simülasyon hizi icin olceklendi
            START_LOW_US   => 200, -- Simülasyon hizi icin olceklendi
            START_HIGH_US  => 30,
            TIMEOUT_US     => 200,
            BIT_THRESH_US  => 45
        )
        port map (
            CLK_100MHz => clk,
            RST        => rst,
            DHT11_DATA => dht_line,
            temp_out   => temp_out,
            hum_out    => hum_out,
            data_valid => data_valid,
            error_flag => error_flag
        );

    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    stim_proc : process
        variable frame_ok   : STD_LOGIC_VECTOR (39 downto 0);
        variable frame_bad  : STD_LOGIC_VECTOR (39 downto 0);
        variable frame_rec  : STD_LOGIC_VECTOR (39 downto 0);
    begin
        rst <= '1';
        wait for 100 ns;
        rst <= '0';

        -- Test 1: Gecerli DHT11 paketi (Nem = 55%, Sicaklik = 26 C, Checksum = 81)
        frame_ok := x"37" & x"00" & x"1A" & x"00" & x"51";
        send_dht11_frame(dht_line, frame_ok);
        wait for 20 us;
        assert temp_out = x"1A" and hum_out = x"37"
            report "FAIL Test 1: Valid temp/hum not latched" severity failure;
        assert data_valid = '1' and error_flag = '0'
            report "FAIL Test 1: Valid/error flags incorrect" severity failure;

        -- Test 2: Hatali Checksum paketi (Nem = 70%, Sicaklik = 42 C, yanlis checksum = FF)
        -- Eski gecerli veriler (26 C, 55%) korunmali ve error_flag = '1' olmali
        frame_bad := x"46" & x"00" & x"2A" & x"00" & x"FF";
        send_dht11_frame(dht_line, frame_bad);
        wait for 20 us;
        assert temp_out = x"1A" and hum_out = x"37"
            report "FAIL Test 2: Corrupted checksum overwrote holding registers" severity failure;
        assert error_flag = '1'
            report "FAIL Test 2: error_flag did not assert on bad checksum" severity failure;

        -- Test 3: Watchdog Timeout (Sensor hic cevap vermiyor)
        wait until dht_line = '0';
        wait until dht_line /= '0';
        wait for 300 us;
        assert error_flag = '1' and temp_out = x"1A" and hum_out = x"37"
            report "FAIL Test 3: Watchdog timeout recovery failed" severity failure;

        -- Test 4: Toparlanma (Yeni gecerli paket: Nem = 48%, Sicaklik = 33 C, Checksum = 81)
        frame_rec := x"30" & x"00" & x"21" & x"00" & x"51";
        send_dht11_frame(dht_line, frame_rec);
        wait for 20 us;
        assert temp_out = x"21" and hum_out = x"30"
            report "FAIL Test 4: Recovery temp/hum update failed" severity failure;
        assert data_valid = '1' and error_flag = '0'
            report "FAIL Test 4: Recovery flags incorrect" severity failure;

        report "ALL DHT11_FSM UNIT TESTS PASSED!" severity note;
        wait;
    end process;

end Sim;
