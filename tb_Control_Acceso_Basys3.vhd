library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_Control_Acceso_Basys3 is
end tb_Control_Acceso_Basys3;

architecture Behavioral of tb_Control_Acceso_Basys3 is

    component Control_Acceso_Basys3
        Port (
            clk            : in  STD_LOGIC;
            reset          : in  STD_LOGIC;
            btn_confirm    : in  STD_LOGIC;
            btn_salida     : in  STD_LOGIC;
            admin_rst      : in  STD_LOGIC;
            admin_logout   : in  STD_LOGIC;
            sw_bit         : in  STD_LOGIC;
            sw_consulta    : in  STD_LOGIC;
            led_ok         : out STD_LOGIC;
            led_denied     : out STD_LOGIC;
            led_locked     : out STD_LOGIC;
            led_admin      : out STD_LOGIC;
            led_bit_in     : out STD_LOGIC;
            ext_led_ok     : out STD_LOGIC;
            ext_led_denied : out STD_LOGIC;
            ext_led_locked : out STD_LOGIC;
            ext_led_admin  : out STD_LOGIC;
            seg            : out STD_LOGIC_VECTOR (6 downto 0);
            an             : out STD_LOGIC_VECTOR (3 downto 0);
            servo_pwm      : out STD_LOGIC
        );
    end component;

    signal clk          : STD_LOGIC := '0';
    signal reset        : STD_LOGIC := '0';
    signal btn_confirm  : STD_LOGIC := '0';
    signal btn_salida   : STD_LOGIC := '0';
    signal admin_rst    : STD_LOGIC := '0';
    signal admin_logout : STD_LOGIC := '0';
    signal sw_bit       : STD_LOGIC := '0';
    signal sw_consulta  : STD_LOGIC := '0';

    signal led_ok         : STD_LOGIC;
    signal led_denied     : STD_LOGIC;
    signal led_locked     : STD_LOGIC;
    signal led_admin      : STD_LOGIC;
    signal led_bit_in     : STD_LOGIC;
    signal ext_led_ok     : STD_LOGIC;
    signal ext_led_denied : STD_LOGIC;
    signal ext_led_locked : STD_LOGIC;
    signal ext_led_admin  : STD_LOGIC;
    signal seg            : STD_LOGIC_VECTOR (6 downto 0);
    signal an             : STD_LOGIC_VECTOR (3 downto 0);
    signal servo_pwm      : STD_LOGIC;

    constant CLK_PERIOD : time := 10 ns;

    procedure ingresar_bit(
        constant valor_bit : in  STD_LOGIC;
        signal   sw        : out STD_LOGIC;
        signal   btn       : out STD_LOGIC
    ) is
    begin
        sw <= valor_bit;
        wait for 20 ns;
        btn <= '1';
        wait for 60 ns; -- Supera DEBOUNCE_LIMIT = 3 ciclos en simulación
        btn <= '0';
        wait for 60 ns;
    end procedure;

begin

    uut: Control_Acceso_Basys3
        Port map (
            clk            => clk,
            reset          => reset,
            btn_confirm    => btn_confirm,
            btn_salida     => btn_salida,
            admin_rst      => admin_rst,
            admin_logout   => admin_logout,
            sw_bit         => sw_bit,
            sw_consulta    => sw_consulta,
            led_ok         => led_ok,
            led_denied     => led_denied,
            led_locked     => led_locked,
            led_admin      => led_admin,
            led_bit_in     => led_bit_in,
            ext_led_ok     => ext_led_ok,
            ext_led_denied => ext_led_denied,
            ext_led_locked => ext_led_locked,
            ext_led_admin  => ext_led_admin,
            seg            => seg,
            an             => an,
            servo_pwm      => servo_pwm
        );

    clk_process: process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    stim_proc: process
    begin
        -- 1. Reset maestro inicial
        reset <= '1';
        wait for 50 ns;
        reset <= '0';
        wait for 50 ns;

        -- 2. Acceso Usuario Regular válido (1010) -> Aforo sube a 1, abre servo
        ingresar_bit('1', sw_bit, btn_confirm);
        ingresar_bit('0', sw_bit, btn_confirm);
        ingresar_bit('1', sw_bit, btn_confirm);
        ingresar_bit('0', sw_bit, btn_confirm);
        wait for 300 ns; -- Espera ventana GRANTED y regreso a IDLE

        -- 3. Salida de 1 persona (Botón 2) -> Aforo baja a 0, abre servo en GRANTED
        btn_salida <= '1';
        wait for 60 ns;
        btn_salida <= '0';
        wait for 300 ns; -- Espera ventana GRANTED de salida y regreso a IDLE

        -- 4. Pulsación extra de salida con aforo en 0 -> Ignorada (no abre puerta)
        btn_salida <= '1';
        wait for 60 ns;
        btn_salida <= '0';
        wait for 100 ns;

        -- 5. Bloqueo por 3 intentos fallidos (0000 x 3) -> Enciende led_locked
        for intento in 1 to 3 loop
            ingresar_bit('0', sw_bit, btn_confirm);
            ingresar_bit('0', sw_bit, btn_confirm);
            ingresar_bit('0', sw_bit, btn_confirm);
            ingresar_bit('0', sw_bit, btn_confirm);
            wait for 300 ns;
        end loop;

        -- 6. Desbloqueo y acceso Administrador (1111) -> Enciende ext_led_admin
        ingresar_bit('1', sw_bit, btn_confirm);
        ingresar_bit('1', sw_bit, btn_confirm);
        ingresar_bit('1', sw_bit, btn_confirm);
        ingresar_bit('1', sw_bit, btn_confirm);
        wait for 300 ns;

        -- 7. Consulta histórica (SW15 = '1')
        sw_consulta <= '1';
        wait for 150 ns;
        sw_consulta <= '0';
        wait for 50 ns;

        -- 8. Cierre de sesión de Administrador (BTNL / admin_logout = '1')
        admin_logout <= '1';
        wait for 60 ns;
        admin_logout <= '0';
        wait for 100 ns;

        assert false report "Simulación completada exitosamente con apertura en salida" severity failure;
    end process;

end Behavioral;
