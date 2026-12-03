library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Control_Acceso_Basys3 is
    Port (
        clk            : in  STD_LOGIC; -- W5 (Reloj 100 MHz)
        reset          : in  STD_LOGIC; -- T18 (BTNU - Reset maestro)
        btn_confirm    : in  STD_LOGIC; -- A14 (JB1 - Botón 1 protoboard: confirmar bit)
        btn_salida     : in  STD_LOGIC; -- A16 (JB2 - Botón 2 protoboard: salida persona)
        admin_rst      : in  STD_LOGIC; -- T17 (BTNR - Desbloqueo físico autorizado)
        admin_logout   : in  STD_LOGIC; -- W19 (BTNL - Cerrar sesión de Administrador)
        sw_bit         : in  STD_LOGIC; -- V17 (SW0 - Bit actual 0 o 1)
        sw_consulta    : in  STD_LOGIC; -- R2  (SW15 - 0: Aforo actual, 1: Total histórico)

        -- LEDs integrados en Basys 3
        led_ok         : out STD_LOGIC; -- U16 (LD0 - Acceso autorizado)
        led_denied     : out STD_LOGIC; -- E19 (LD1 - Acceso denegado)
        led_locked     : out STD_LOGIC; -- U19 (LD2 - Sistema bloqueado)
        led_admin      : out STD_LOGIC; -- L1  (LD15 - Sesión Admin activa)
        led_bit_in     : out STD_LOGIC; -- P1  (LD14 - Espejo visual de SW0)

        -- LEDs externos en Protoboard (PMOD JA)
        ext_led_ok     : out STD_LOGIC; -- L2  (JA2 - LED Verde)
        ext_led_denied : out STD_LOGIC; -- J2  (JA3 - LED Rojo)
        ext_led_locked : out STD_LOGIC; -- G2  (JA4 - LED Amarillo)
        ext_led_admin  : out STD_LOGIC; -- H1  (JA7 - LED Transparente/Azul Admin)

        -- Display de 7 segmentos multiplexado (Ánodo común)
        seg            : out STD_LOGIC_VECTOR (6 downto 0); -- CA..CG
        an             : out STD_LOGIC_VECTOR (3 downto 0); -- AN0..AN3

        -- Actuador físico
        servo_pwm      : out STD_LOGIC  -- J1  (JA1 - Señal PWM Servomotor SG90)
    );
end Control_Acceso_Basys3;

architecture Behavioral of Control_Acceso_Basys3 is

    -- Constantes de tiempo para reloj de 100 MHz (10 ns por ciclo)
    -- Nota: En hardware real usar HOLD_CYCLES = 200_000_000 (2 s) y DEBOUNCE_LIMIT = 2_000_000 (20 ms)
    constant HOLD_CYCLES    : integer := 200_000_000; -- 2 segundos en GRANTED/DENIED
    constant DEBOUNCE_LIMIT : integer := 2_000_000;   -- 20 ms filtro antirrebote
    constant PWM_PERIOD     : integer := 2_000_000;   -- 20 ms (50 Hz) para SG90
    constant PWM_CLOSED     : integer := 100_000;     -- 1.0 ms (0 grados - Cerrado)
    constant PWM_OPEN       : integer := 175_000;     -- 1.75 ms (~75 grados - Abierto sin tope mecánico)
    constant MAX_AFORO      : integer := 15;          -- Cupo máximo del laboratorio

    -- Contraseñas de 4 bits
    constant PW_REG   : STD_LOGIC_VECTOR(3 downto 0) := "1010";
    constant PW_ADMIN : STD_LOGIC_VECTOR(3 downto 0) := "1111";

    -- Estados de la FSM
    type state_type is (IDLE, CAPTURE, VALIDATE, GRANTED, DENIED, LOCKED);
    signal state : state_type := IDLE;

    -- Señales de antirrebote y detección de flancos
    signal db_conf_cnt : integer range 0 to DEBOUNCE_LIMIT := 0;
    signal db_sal_cnt  : integer range 0 to DEBOUNCE_LIMIT := 0;
    signal conf_clean  : STD_LOGIC := '0';
    signal sal_clean   : STD_LOGIC := '0';
    signal conf_prev   : STD_LOGIC := '0';
    signal sal_prev    : STD_LOGIC := '0';

    -- Registros de clave, contadores y temporizador
    signal shift_reg    : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal bit_count    : integer range 0 to 4 := 0;
    signal error_count  : integer range 0 to 3 := 0;
    signal aforo_count  : integer range 0 to 15 := 0;
    signal total_access : integer range 0 to 99 := 0;
    signal hold_timer   : integer range 0 to HOLD_CYCLES := 0;
    signal admin_active : STD_LOGIC := '0';

    -- Señales internas para LEDs
    signal s_ok     : STD_LOGIC := '0';
    signal s_denied : STD_LOGIC := '0';
    signal s_locked : STD_LOGIC := '0';

    -- Señales para multiplexación de displays de 7 segmentos
    signal mux_counter : unsigned(16 downto 0) := (others => '0');
    signal digit_sel   : STD_LOGIC_VECTOR(1 downto 0);
    signal current_char: STD_LOGIC_VECTOR(4 downto 0);
    signal disp_val    : integer range 0 to 99 := 0;
    signal tens_digit  : integer range 0 to 9 := 0;
    signal units_digit : integer range 0 to 9 := 0;

    -- Señal para contador PWM del servomotor
    signal pwm_cnt     : integer range 0 to PWM_PERIOD := 0;

begin

    -- =========================================================================
    -- 1. FILTRO ANTIRREBOTE (DEBOUNCER) PARA BOTONES EXTERNOS EN PROTOBOARD
    -- =========================================================================
    process(clk, reset)
    begin
        if reset = '1' then
            db_conf_cnt <= 0;
            db_sal_cnt  <= 0;
            conf_clean  <= '0';
            sal_clean   <= '0';
        elsif rising_edge(clk) then
            -- Antirrebote Botón 1 (Confirmar Bit)
            if btn_confirm /= conf_clean then
                if db_conf_cnt = DEBOUNCE_LIMIT - 1 then
                    conf_clean  <= btn_confirm;
                    db_conf_cnt <= 0;
                else
                    db_conf_cnt <= db_conf_cnt + 1;
                end if;
            else
                db_conf_cnt <= 0;
            end if;

            -- Antirrebote Botón 2 (Salida)
            if btn_salida /= sal_clean then
                if db_sal_cnt = DEBOUNCE_LIMIT - 1 then
                    sal_clean  <= btn_salida;
                    db_sal_cnt <= 0;
                else
                    db_sal_cnt <= db_sal_cnt + 1;
                end if;
            else
                db_sal_cnt <= 0;
            end if;
        end if;
    end process;

    -- =========================================================================
    -- 2. MÁQUINA DE ESTADOS FINITA (FSM) Y CONTROL DE AFORO / CHALLENGE
    -- =========================================================================
    process(clk, reset)
        variable conf_edge : boolean;
        variable sal_edge  : boolean;
    begin
        if reset = '1' then
            state        <= IDLE;
            shift_reg    <= (others => '0');
            bit_count    <= 0;
            error_count  <= 0;
            aforo_count  <= 0;
            total_access <= 0;
            hold_timer   <= 0;
            admin_active <= '0';
            conf_prev    <= '0';
            sal_prev     <= '0';
        elsif rising_edge(clk) then
            -- Detección de flanco de subida en botones limpios
            conf_edge := (conf_clean = '1' and conf_prev = '0');
            sal_edge  := (sal_clean = '1' and sal_prev = '0');
            conf_prev <= conf_clean;
            sal_prev  <= sal_clean;

            -- Cierre de sesión de Administrador con BTNL
            if admin_logout = '1' then
                admin_active <= '0';
            end if;

            -- Desbloqueo físico de emergencia mediante BTNR
            if admin_rst = '1' and state = LOCKED then
                state        <= IDLE;
                error_count  <= 0;
                bit_count    <= 0;
                admin_active <= '1';
            else
                case state is
                    when IDLE =>
                        hold_timer <= 0;
                        if conf_edge then
                            shift_reg <= "000" & sw_bit;
                            bit_count <= 1;
                            state     <= CAPTURE;
                        elsif sal_edge then
                            if aforo_count > 0 then
                                aforo_count <= aforo_count - 1;
                                hold_timer  <= 0;
                                state       <= GRANTED;
                            end if;
                        end if;

                    when CAPTURE =>
                        if conf_edge then
                            shift_reg <= shift_reg(2 downto 0) & sw_bit;
                            if bit_count = 3 then
                                bit_count <= 0;
                                state     <= VALIDATE;
                            else
                                bit_count <= bit_count + 1;
                            end if;
                        end if;

                    when VALIDATE =>
                        if shift_reg = PW_ADMIN then
                            -- Clave Administrador (1111): desbloquea siempre y activa sesión
                            error_count  <= 0;
                            admin_active <= '1';
                            if aforo_count < MAX_AFORO then
                                aforo_count <= aforo_count + 1;
                            end if;
                            if total_access < 99 then
                                total_access <= total_access + 1;
                            end if;
                            hold_timer <= 0;
                            state      <= GRANTED;

                        elsif error_count >= 3 then
                            -- Si ya estaba bloqueado y no fue clave admin, permanece en LOCKED
                            state <= LOCKED;

                        elsif shift_reg = PW_REG then
                            -- Clave Usuario Regular (1010)
                            if aforo_count < MAX_AFORO then
                                error_count <= 0;
                                aforo_count <= aforo_count + 1;
                                if total_access < 99 then
                                    total_access <= total_access + 1;
                                end if;
                                hold_timer <= 0;
                                state      <= GRANTED;
                            else
                                -- Cupo lleno (15 personas)
                                hold_timer <= 0;
                                state      <= DENIED;
                            end if;

                        else
                            -- Contraseña incorrecta
                            if error_count + 1 >= 3 then
                                error_count <= 3;
                                state       <= LOCKED;
                            else
                                error_count <= error_count + 1;
                                hold_timer  <= 0;
                                state       <= DENIED;
                            end if;
                        end if;

                    when GRANTED =>
                        if hold_timer < HOLD_CYCLES - 1 then
                            hold_timer <= hold_timer + 1;
                        else
                            hold_timer <= 0;
                            state      <= IDLE;
                        end if;

                    when DENIED =>
                        if hold_timer < HOLD_CYCLES - 1 then
                            hold_timer <= hold_timer + 1;
                        else
                            hold_timer <= 0;
                            state      <= IDLE;
                        end if;

                    when LOCKED =>
                        -- En estado bloqueado solo permite capturar clave para validar Admin (1111)
                        if conf_edge then
                            shift_reg <= shift_reg(2 downto 0) & sw_bit;
                            if bit_count = 3 then
                                bit_count <= 0;
                                state     <= VALIDATE;
                            else
                                bit_count <= bit_count + 1;
                            end if;
                        end if;
                end case;
            end if;
        end if;
    end process;

    -- =========================================================================
    -- 3. ASIGNACIÓN DE LEDS (PLACA BASYS 3 + PROTOBOARD)
    -- =========================================================================
    s_ok     <= '1' when state = GRANTED else '0';
    s_denied <= '1' when state = DENIED  else '0';
    s_locked <= '1' when state = LOCKED  else '0';

    led_ok         <= s_ok;
    led_denied     <= s_denied;
    led_locked     <= s_locked;
    led_admin      <= admin_active;
    led_bit_in     <= sw_bit;

    ext_led_ok     <= s_ok;
    ext_led_denied <= s_denied;
    ext_led_locked <= s_locked;
    ext_led_admin  <= admin_active;

    -- =========================================================================
    -- 4. CONTROLADOR MULTIPLEXADO DE DISPLAYS DE 7 SEGMENTOS
    -- =========================================================================
    process(clk)
    begin
        if rising_edge(clk) then
            mux_counter <= mux_counter + 1;
        end if;
    end process;

    digit_sel <= std_logic_vector(mux_counter(16 downto 15));

    -- Selección del número a mostrar: Total histórico si SW15='1' y Admin activo; si no, Aforo
    disp_val    <= total_access when (admin_active = '1' and sw_consulta = '1') else aforo_count;
    tens_digit  <= disp_val / 10;
    units_digit <= disp_val mod 10;

    -- Selección del carácter por cada dígito (AN3: Estado, AN2: Guión '-', AN1: Decenas, AN0: Unidades)
    process(digit_sel, state, admin_active, tens_digit, units_digit)
    begin
        case digit_sel is
            when "00" => -- AN0 (Derecha: Unidades)
                an           <= "1110";
                current_char <= std_logic_vector(to_unsigned(units_digit, 5));
            when "01" => -- AN1 (Decenas)
                an           <= "1101";
                current_char <= std_logic_vector(to_unsigned(tens_digit, 5));
            when "10" => -- AN2 (Separador '-')
                an           <= "1011";
                current_char <= "10000"; -- Código 16 = Guión
            when others => -- AN3 (Izquierda: Letra de Estado)
                an <= "0111";
                if state = LOCKED then
                    current_char <= "10001"; -- Código 17 = 'L' (Locked)
                elsif state = DENIED then
                    current_char <= "10010"; -- Código 18 = 'E' (Error/Denied)
                elsif state = CAPTURE then
                    current_char <= "10011"; -- Código 19 = 'C' (Capturando)
                elsif admin_active = '1' then
                    current_char <= "10100"; -- Código 20 = 'A' (Admin activo)
                else
                    current_char <= "11111"; -- Apagado en IDLE normal
                end if;
        end case;
    end process;

    -- Decodificador a 7 segmentos (Activo en bajo: '0' enciende segmento; orden CG..CA)
    process(current_char)
    begin
        case current_char is
            when "00000" => seg <= "1000000"; -- 0
            when "00001" => seg <= "1111001"; -- 1
            when "00010" => seg <= "0100100"; -- 2
            when "00011" => seg <= "0110000"; -- 3
            when "00100" => seg <= "0011001"; -- 4
            when "00101" => seg <= "0010010"; -- 5
            when "00110" => seg <= "0000010"; -- 6
            when "00111" => seg <= "1111000"; -- 7
            when "01000" => seg <= "0000000"; -- 8
            when "01001" => seg <= "0010000"; -- 9
            when "10000" => seg <= "0111111"; -- '-'
            when "10001" => seg <= "1000111"; -- 'L'
            when "10010" => seg <= "0000110"; -- 'E'
            when "10011" => seg <= "1000110"; -- 'C'
            when "10100" => seg <= "0001000"; -- 'A'
            when others  => seg <= "1111111"; -- Apagado
        end case;
    end process;

    -- =========================================================================
    -- 5. GENERADOR PWM (50 HZ) PARA SERVOMOTOR SG90
    -- =========================================================================
    process(clk, reset)
        variable pulse_width : integer range 0 to PWM_PERIOD;
    begin
        if reset = '1' then
            pwm_cnt   <= 0;
            servo_pwm <= '0';
        elsif rising_edge(clk) then
            if state = GRANTED then
                pulse_width := PWM_OPEN;   -- 1.75 ms (Puerta abierta)
            else
                pulse_width := PWM_CLOSED; -- 1.0 ms (Puerta cerrada 0°)
            end if;

            if pwm_cnt < PWM_PERIOD - 1 then
                pwm_cnt <= pwm_cnt + 1;
            else
                pwm_cnt <= 0;
            end if;

            if pwm_cnt < pulse_width then
                servo_pwm <= '1';
            else
                servo_pwm <= '0';
            end if;
        end if;
    end process;

end Behavioral;
