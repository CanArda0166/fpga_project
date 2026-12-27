library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_dht11_fsm is
end tb_dht11_fsm;

architecture Sim of tb_dht11_fsm is
    signal clk        : STD_LOGIC := '0';
    signal dht_data   : STD_LOGIC := 'Z';
    signal temp_out   : STD_LOGIC_VECTOR(7 downto 0);
    signal hum_out    : STD_LOGIC_VECTOR(7 downto 0);
    signal data_valid : STD_LOGIC;

    -- Use 1 MHz clock (1 us period) so US=1 keeps real DHT11 microsecond timings fast in sim
    constant CLK_PERIOD : time := 1 us;

    procedure send_dht11_frame (
        signal line    : inout STD_LOGIC;
        constant frame : in    STD_LOGIC_VECTOR(39 downto 0)
    ) is
    begin
        -- Wait for FPGA 20 ms start pulse (low) and release (high-Z)
        line <= 'Z';
        wait until line = '0';
        wait until line /= '0';

        -- Simulate pull-up high period before DHT11 handshake (30 us)
        line <= '1';
        wait for 30 us;

        -- DHT11 handshake: 80 us low + 80 us high
        line <= '0';
        wait for 80 us;
        line <= '1';
        wait for 80 us;

        -- 40 data bits (MSB first): 50 us low + 70 us high ('1') or 27 us high ('0')
        for i in 39 downto 0 loop
            line <= '0';
            wait for 50 us;
            line <= '1';
            if frame(i) = '1' then
                wait for 70 us;
            else
                wait for 27 us;
            end if;
        end loop;

        -- End-of-frame 50 us low, then release bus to pull-up '1'
        line <= '0';
        wait for 50 us;
        line <= '1';
        wait for 20 us;
        line <= 'Z';
    end procedure;

begin
    uut : entity work.dht11_fsm
        generic map (
            CLK_HZ => 1_000_000
        )
        port map (
            clk        => clk,
            dht_data   => dht_data,
            temp_out   => temp_out,
            hum_out    => hum_out,
            data_valid => data_valid
        );

    clk_proc : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    stim_proc : process
        variable frame_valid : STD_LOGIC_VECTOR(39 downto 0);
        variable frame_bad   : STD_LOGIC_VECTOR(39 downto 0);
    begin
        -- Test 1: Valid frame (Hum = 54% = 0x36, Temp = 27 C = 0x1B, Checksum = 81 = 0x51)
        frame_valid := x"36" & x"00" & x"1B" & x"00" & x"51";
        send_dht11_frame(dht_data, frame_valid);
        wait for 20 us;
        assert temp_out = x"1B" and hum_out = x"36"
            report "FAIL Test 1: Valid temp/hum not stored" severity failure;
        assert data_valid = '1'
            report "FAIL Test 1: data_valid must be '1' on valid checksum" severity failure;

        -- Test 2: Corrupted checksum (Hum = 70%, Temp = 42 C, bad checksum = 0xFF)
        -- Previous valid values (27 C, 54%) must be retained and data_valid cleared
        frame_bad := x"46" & x"00" & x"2A" & x"00" & x"FF";
        send_dht11_frame(dht_data, frame_bad);
        wait for 20 us;
        assert temp_out = x"1B" and hum_out = x"36"
            report "FAIL Test 2: Corrupted checksum overwrote holding registers" severity failure;
        assert data_valid = '0'
            report "FAIL Test 2: data_valid must be '0' on bad checksum" severity failure;

        -- Test 3: Watchdog timeout (no sensor response for >10 ms)
        dht_data <= 'Z';
        wait until dht_data = '0';
        wait until dht_data /= '0';
        dht_data <= '1';
        wait for 12 ms;
        assert temp_out = x"1B" and hum_out = x"36"
            report "FAIL Test 3: Holding registers changed during timeout" severity failure;
        assert data_valid = '0'
            report "FAIL Test 3: data_valid must be '0' after timeout" severity failure;

        report "ALL DHT11_FSM UNIT TESTS PASSED!" severity note;
        wait;
    end process;
end Sim;
