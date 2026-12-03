## ============================================================================
## Archivo de Restricciones (.xdc) - Control de Acceso Basys 3 + Protoboard
## ============================================================================

## Reloj del sistema (100 MHz)
set_property -dict { PACKAGE_PIN W5   IOSTANDARD LVCMOS33 } [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## Botones integrados en Basys 3
set_property -dict { PACKAGE_PIN T18  IOSTANDARD LVCMOS33 } [get_ports reset]        ;# BTNU (Reset maestro)
set_property -dict { PACKAGE_PIN T17  IOSTANDARD LVCMOS33 } [get_ports admin_rst]    ;# BTNR (Desbloqueo físico)
set_property -dict { PACKAGE_PIN W19  IOSTANDARD LVCMOS33 } [get_ports admin_logout] ;# BTNL (Cerrar sesión Admin)

## Switches integrados en Basys 3
set_property -dict { PACKAGE_PIN V17  IOSTANDARD LVCMOS33 } [get_ports sw_bit]      ;# SW0
set_property -dict { PACKAGE_PIN R2   IOSTANDARD LVCMOS33 } [get_ports sw_consulta] ;# SW15

## LEDs integrados en Basys 3
set_property -dict { PACKAGE_PIN U16  IOSTANDARD LVCMOS33 } [get_ports led_ok]     ;# LD0
set_property -dict { PACKAGE_PIN E19  IOSTANDARD LVCMOS33 } [get_ports led_denied] ;# LD1
set_property -dict { PACKAGE_PIN U19  IOSTANDARD LVCMOS33 } [get_ports led_locked] ;# LD2
set_property -dict { PACKAGE_PIN P1   IOSTANDARD LVCMOS33 } [get_ports led_bit_in] ;# LD14
set_property -dict { PACKAGE_PIN L1   IOSTANDARD LVCMOS33 } [get_ports led_admin]  ;# LD15

## Display de 7 segmentos multiplexado (Cátodos CA..CG y Ánodos AN0..AN3)
set_property -dict { PACKAGE_PIN W7   IOSTANDARD LVCMOS33 } [get_ports {seg[0]}] ;# CA
set_property -dict { PACKAGE_PIN W6   IOSTANDARD LVCMOS33 } [get_ports {seg[1]}] ;# CB
set_property -dict { PACKAGE_PIN U8   IOSTANDARD LVCMOS33 } [get_ports {seg[2]}] ;# CC
set_property -dict { PACKAGE_PIN V8   IOSTANDARD LVCMOS33 } [get_ports {seg[3]}] ;# CD
set_property -dict { PACKAGE_PIN U5   IOSTANDARD LVCMOS33 } [get_ports {seg[4]}] ;# CE
set_property -dict { PACKAGE_PIN V5   IOSTANDARD LVCMOS33 } [get_ports {seg[5]}] ;# CF
set_property -dict { PACKAGE_PIN U7   IOSTANDARD LVCMOS33 } [get_ports {seg[6]}] ;# CG

set_property -dict { PACKAGE_PIN U2   IOSTANDARD LVCMOS33 } [get_ports {an[0]}]
set_property -dict { PACKAGE_PIN U4   IOSTANDARD LVCMOS33 } [get_ports {an[1]}]
set_property -dict { PACKAGE_PIN V4   IOSTANDARD LVCMOS33 } [get_ports {an[2]}]
set_property -dict { PACKAGE_PIN W4   IOSTANDARD LVCMOS33 } [get_ports {an[3]}]

## Puerto PMOD JA: Servomotor SG90 + 4 LEDs externos en Protoboard
set_property -dict { PACKAGE_PIN J1   IOSTANDARD LVCMOS33 } [get_ports servo_pwm]      ;# JA1 (Pin 1)
set_property -dict { PACKAGE_PIN L2   IOSTANDARD LVCMOS33 } [get_ports ext_led_ok]     ;# JA2 (Pin 2 - Verde)
set_property -dict { PACKAGE_PIN J2   IOSTANDARD LVCMOS33 } [get_ports ext_led_denied] ;# JA3 (Pin 3 - Rojo)
set_property -dict { PACKAGE_PIN G2   IOSTANDARD LVCMOS33 } [get_ports ext_led_locked] ;# JA4 (Pin 4 - Amarillo)
set_property -dict { PACKAGE_PIN H1   IOSTANDARD LVCMOS33 } [get_ports ext_led_admin]  ;# JA7 (Pin 7 - Admin)

## Puerto PMOD JB: 2 Push Buttons externos en Protoboard (Pull-Down)
set_property -dict { PACKAGE_PIN A14  IOSTANDARD LVCMOS33 } [get_ports btn_confirm] ;# JB1 (Pin 1 - Botón 1)
set_property -dict { PACKAGE_PIN A16  IOSTANDARD LVCMOS33 } [get_ports btn_salida]  ;# JB2 (Pin 2 - Botón 2)

## Configuración recomendada de voltaje para Basys 3
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
