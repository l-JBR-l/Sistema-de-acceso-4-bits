# Proyecto: Sistema de Control de Acceso y Aforo para un Laboratorio en VHDL

Desarrollo práctico de un **Sistema de Control de Acceso y Aforo para un Laboratorio** en **VHDL** desplegado sobre la tarjeta FPGA **Digilent Basys 3**, integrando captura secuencial de contraseña de 4 bits, diferenciación de roles (**Usuario Regular** y **Administrador**), bloqueo por tres intentos fallidos, control de aforo máximo (15 personas), consulta de historial acumulado, displays de 7 segmentos multiplexados y apertura física mediante un servomotor SG90 controlado por PWM.

![Hardware: Basys 3](https://img.shields.io/badge/hardware-Basys%203-1F6FEB)
![Lenguaje: VHDL](https://img.shields.io/badge/lenguaje-VHDL-945DB7)
![Curso: LRT2022 Diseño Digital](https://img.shields.io/badge/curso-LRT2022%20Dise%C3%B1o%20Digital-0969DA)
![Simulación: EDA Playground](https://img.shields.io/badge/simulaci%C3%B3n-EDA%20Playground-2EA043)

**Fecha de desarrollo:** 27 de noviembre de 2026  
**Institución:** Universidad de las Américas Puebla (UDLAP) — Escuela de Ingeniería, Departamento de Computación, Electrónica y Mecatrónica (CEM)

![Vista panorámica del sistema completo durante una prueba](media/images/fig01_vista_panoramica.jpeg)

---

## 📖 Introducción

El control de acceso en laboratorios de electrónica y computación es fundamental para garantizar la seguridad de los equipos, evitar el hacinamiento y llevar un registro en tiempo real de la ocupación. Los métodos tradicionales —como llaves físicas o vigilancia manual— son propensos a errores humanos, extravíos y carecen de diferenciación de privilegios o conteo automatizado de aforo.

Este repositorio documenta el diseño, la simulación funcional y la implementación física de un **Sistema Digital de Control de Acceso y Aforo** sobre una FPGA **Xilinx/AMD Artix-7 (`XC7A35T-1CPG236C`)** en la plataforma **Digilent Basys 3**, cumpliendo tanto con los requerimientos base del sistema como con el **desafío adicional (Challenge)** de construir un prototipo físico completo con doble nivel de privilegios y consulta histórica.

- **Simulación interactiva en línea (EDA Playground):** [https://edaplayground.com/x/TnAY](https://edaplayground.com/x/TnAY) *(nota: para simulación rápida, escale `HOLD_CYCLES := 20` y `DEBOUNCE_LIMIT := 3` como se detalla en la sección de simulación)*.
- **Arquitectura modular concurrente:** Combina diseño conductual (FSM), flujo de datos (LEDs y decodificación de 7 segmentos) e integración estructural en `Control_Acceso_Basys3.vhd`.
- **Validación integral:** Verificado mediante testbench automatizado (`tb_Control_Acceso_Basys3.vhd`) y pruebas documentadas en hardware real con protoboard, fuente regulada y servomotor SG90.

---

## 🎯 Objetivos del Proyecto

### Objetivo General
Diseñar e implementar un sistema digital de control de acceso para un laboratorio utilizando la FPGA **Basys 3**, que gestione contraseñas secuenciales de 4 bits, controle un aforo máximo de **15 personas**, muestre información en displays de 7 segmentos multiplexados y accione una puerta mediante un servomotor SG90, incluyendo un modo administrador con privilegios adicionales.

### Objetivos Específicos
- Diseñar una **Máquina de Estados Finitos (FSM) tipo Moore** síncrona a 100 MHz para gestionar captura, validación, autorización, denegación y bloqueo.
- Implementar un **registro de desplazamiento (shift register)** de 4 bits para la captura serial de la contraseña.
- Desarrollar la lógica de comparación con jerarquía de roles: **Usuario Regular (`1010`)** y **Administrador (`1111`)**.
- Implementar un **contador de aforo** con capacidad máxima de 15 personas y un **contador histórico acumulado** de ingresos autorizados (00–99).
- Diseñar un **controlador multiplexado de displays de 7 segmentos** de 4 dígitos y un **generador PWM de 50 Hz** para el servomotor SG90.
- Incorporar **filtros antirrebote digitales de 20 ms** para los pulsadores externos en protoboard y verificar todo el sistema mediante un testbench en VHDL.

---

## ⚠️ Aviso de Seguridad y Consideraciones de Hardware

Este proyecto se publica con fines educativos bajo licencia MIT. Antes de energizar o cablear la tarjeta Basys 3, verifique la asignación de pines, el estándar lógico `LVCMOS33` y el aislamiento entre fuentes de alimentación.

> [!IMPORTANT]
> **Aislamiento de Rieles de Alimentación (`3.3 V` Lógica vs. `5.0 V` Potencia del Servomotor):**
> - El pin **`VCC` del puerto PMOD (`JA6`)** de la Basys 3 suministra **3.3 V** exclusivamente para alimentar los dos pulsadores externos en configuración pull-down (`JB1`, `JB2`).
> - Una **fuente de alimentación DC externa regulada a `5.0 V` con límite de corriente de `1.0 A`** alimenta exclusivamente al **servomotor SG90**, evitando que los picos de corriente del motor provoquen caídas de voltaje o reinicios en la FPGA.
> - **Nunca conecte entre sí el riel positivo de `+3.3 V` con el riel positivo de `+5.0 V`.** Conecte **únicamente sus tierras (`GND`) en común** junto con `PMOD JA5` (`GND`) y el puente entre rieles azules de la protoboard para mantener una referencia compartida de `0 V`.

---

## 🔧 Hardware y Arquitectura Física

### Lista de Materiales (BOM)
- **1x Tarjeta FPGA Digilent Basys 3** (AMD/Xilinx Artix-7 `XC7A35T`, reloj interno de 100 MHz en pin `W5`)
- **1x Protoboard (830 puntos)** y cables Dupont macho-macho / macho-hembra
- **2x Pulsadores táctiles (Push Buttons)** + **2x Resistencias Pull-Down de 10 kΩ** (conectados a `PMOD JB1` y `JB2`)
- **4x LEDs indicadores** (Verde, Rojo, Amarillo y Transparente/Azul) + **4x Resistencias limitadoras de 220 Ω** (conectados a `PMOD JA2`–`JA4`, `JA7`)
- **1x Micro Servomotor SG90** (señal de control PWM en `PMOD JA1`)
- **1x Fuente de alimentación de laboratorio DC** ajustada a `5.0 V / 1.0 A` (ej. Rigol DP832)

### Detalle de Conexiones en PMOD y Protoboard

| Puertos PMOD (`JA` y `JB`) | Circuito Externo en Protoboard |
| :---: | :---: |
| ![Detalle de puertos PMOD JA y JB](media/images/fig02_detalle_pmod.jpeg) | ![Detalle del circuito en protoboard](media/images/fig03_detalle_protoboard.jpeg) |

### Tabla Completa de Asignación de Pines (`Basys3_Prototipo.xdc`)

| Señal VHDL | Dirección | Pin FPGA | Ubicación Física | Función en el Sistema |
| :--- | :--- | :--- | :--- | :--- |
| `clk` | Entrada | `W5` | Oscilador interno | Reloj maestro de 100 MHz (período de 10 ns) |
| `reset` | Entrada | `T18` | Botón `BTNU` (Placa) | Reinicio maestro (`aforo = 0`, estado `IDLE`) |
| `admin_rst` | Entrada | `T17` | Botón `BTNR` (Placa) | Desbloqueo físico autorizado desde `LOCKED` (activa modo Admin) |
| `admin_logout` | Entrada | `W19` | Botón `BTNL` (Placa) | Cierre explícito de la sesión de Administrador |
| `sw_bit` | Entrada | `V17` | Switch `SW0` (Placa) | Selección serial del bit actual (`0` o `1`) |
| `sw_consulta` | Entrada | `R2` | Switch `SW15` (Placa) | Challenge: `0` muestra aforo actual; `1` muestra historial total (en Admin) |
| `btn_confirm` | Entrada | `A14` | Botón externo `B1` (`JB1`) | Confirma cada bit de la contraseña (filtro antirrebote 20 ms) |
| `btn_salida` | Entrada | `A16` | Botón externo `B2` (`JB2`) | Registra salida de una persona (`aforo - 1`) y abre puerta 2 s |
| `servo_pwm` | Salida | `J1` | Servomotor SG90 (`JA1`) | Señal PWM 50 Hz (`1.0 ms` = `0°` cerrado; `1.75 ms` = `~75°` abierto) |
| `led_ok` / `ext_led_ok` | Salida | `U16` / `L2` | `LD0` + LED Verde (`JA2`) | Acceso o salida autorizada (ventana de 2 s) |
| `led_denied` / `ext_led_denied` | Salida | `E19` / `J2` | `LD1` + LED Rojo (`JA3`) | Contraseña errónea o laboratorio lleno `15/15` (ventana de 2 s) |
| `led_locked` / `ext_led_locked` | Salida | `U19` / `G2` | `LD2` + LED Amarillo (`JA4`) | Sistema bloqueado tras 3 intentos fallidos consecutivos |
| `led_admin` / `ext_led_admin` | Salida | `L1` / `H1` | `LD15` + LED Transparente (`JA7`) | Sesión de Administrador activa |
| `led_bit_in` | Salida | `P1` | LED `LD14` (Placa) | Espejo visual en tiempo real del estado de `SW0` |
| `seg[6:0]` / `an[3:0]` | Salida | `W7..U7` / `U2..W4` | Display 7-Seg (4 dígitos) | Estado en `AN3` (`C`, `E`, `L`, `A`), guión `-` en `AN2` y conteo `00`–`99` en `AN1..AN0` |

---

## 🛠️ Configuración y Puesta en Marcha

### Ejecución en Hardware Real (Xilinx Vivado)
1. Ensamble el circuito en la protoboard y configure la fuente DC externa en **`5.0 V` / `1.0 A`**.
2. Cree un proyecto RTL en **Vivado** seleccionando la tarjeta **Basys 3 (`xc7a35tcpg236-1`)**.
3. Añada `src/Control_Acceso_Basys3.vhd` en *Design Sources*, `src/Basys3_Prototipo.xdc` en *Constraints* y `sim/tb_Control_Acceso_Basys3.vhd` en *Simulation Sources*.
4. Asegúrese de que las constantes de tiempo en `Control_Acceso_Basys3.vhd` estén en sus valores de hardware real (`HOLD_CYCLES := 200_000_000` y `DEBOUNCE_LIMIT := 2_000_000`).
5. Ejecute **Generate Bitstream**, abra **Hardware Manager** y programe el dispositivo mediante **Program Device**.

### Simulación Rápida (EDA Playground / Vivado Simulator)
- Proyecto listo en **EDA Playground**: [https://edaplayground.com/x/TnAY](https://edaplayground.com/x/TnAY)
- Para evitar tiempos de simulación excesivos al simular a 100 MHz (`10 ns`), ajuste temporalmente las constantes en `Control_Acceso_Basys3.vhd` a:
  ```vhdl
  constant HOLD_CYCLES    : integer := 20; -- 200 ns en simulación
  constant DEBOUNCE_LIMIT : integer := 3;  -- 30 ns en simulación
  ```

---

## 🎮 Reglas de Operación del Sistema

1. **Captura Secuencial (`CAPTURE`):** Coloque cada bit (`0` o `1`) en `SW0` (verificable en `LD14`) y oprima **Botón 1 (`B1`)** cuatro veces. El display muestra `C-00` durante la captura.
2. **Acceso de Usuario Regular (`1010`):** Si `aforo_count < 15`, concede acceso (`GRANTED`), enciende el **LED Verde** (`LD0` + `JA2`), gira el **servomotor SG90 a `~75°`** durante **2 segundos** e incrementa tanto `aforo_count` como `total_access`. Si el laboratorio está lleno (`15/15`), pasa a `DENIED` (`E-15` y LED Rojo).
3. **Salida de Usuarios (`B2`):** Oprimir **Botón 2 (`B2`)** en estado `IDLE` cuando `aforo_count > 0` decrementa el aforo en 1 y abre el servomotor durante **2 segundos** sin modificar `total_access`. Si `aforo_count = 0`, la pulsación se ignora.
4. **Bloqueo de Seguridad (`LOCKED`):** Tres contraseñas incorrectas consecutivas bloquean el sistema (`L-00` en display y **LED Amarillo** `LD2` + `JA4` encendido), ignorando la contraseña regular `1010`.
5. **Modo Administrador (`1111` — Challenge):** Ingresar `1111` (incluso desde `LOCKED`) o presionar el desbloqueo físico **`BTNR`** limpia el bloqueo y activa la sesión de Administrador (`A-01`, `LD15` y `JA7` encendidos). En este modo, subir **`SW15`** muestra el **total histórico acumulado (`00`–`99`)**; presionar **`BTNL`** cierra la sesión de administrador (`admin_active <= '0'`).

---

## 📂 Estructura del Repositorio

```plaintext
├── src/
│   ├── Control_Acceso_Basys3.vhd      # Diseño RTL principal (5 bloques concurrentes en VHDL)
│   └── Basys3_Prototipo.xdc           # Archivo de restricciones físicas para Basys 3
├── sim/
│   └── tb_Control_Acceso_Basys3.vhd   # Banco de pruebas automatizado en VHDL
├── media/
│   ├── images/                        # Fotografías del montaje físico y estados operativos (.jpeg)
│   └── videos/                        # Videos cortos de demostración funcional (.mp4)
└── README.md                          # Documentación técnica, validación y análisis del proyecto
```

---

## 💻 Arquitectura Interna en VHDL

El módulo `Control_Acceso_Basys3.vhd` implementa cinco bloques concurrentes sincronizados con el reloj de `100 MHz`:

1. **Filtro Antirrebote y Detección de Flancos:** Dos contadores (`db_conf_cnt`, `db_sal_cnt`) exigen `2,000,000` ciclos estables (`20 ms`) para actualizar `conf_clean` y `sal_clean`, generando pulsos de un ciclo (`conf_edge`, `sal_edge`).
2. **FSM Tipo Moore de 6 Estados (`IDLE`, `CAPTURE`, `VALIDATE`, `GRANTED`, `DENIED`, `LOCKED`):** Gestiona el registro de desplazamiento `shift_reg(3 downto 0)`, la evaluación por prioridad (`1111` Admin > bloqueo `error_count >= 3` > `1010` Regular), los contadores `aforo_count` y `total_access`, y el temporizador `hold_timer` de `2.0 s`.
3. **Controlador Dual de LEDs:** Sincroniza en paralelo los indicadores de la placa (`LD0`, `LD1`, `LD2`, `LD15`, `LD14`) con los LEDs externos de la protoboard (`JA2`, `JA3`, `JA4`, `JA7`).
4. **Multiplexación y Decodificación de 7 Segmentos:** Un contador de 17 bits (`mux_counter`) barre los 4 dígitos de ánodo común (`AN3`–`AN0`) a `~763 Hz`, conmutando entre `aforo_count` y `total_access` cuando `admin_active = '1'` y `sw_consulta = '1'`.
5. **Generador PWM de 50 Hz:** Contador `pwm_cnt` de `2,000,000` ciclos (`20 ms`) que entrega pulsos de `1.75 ms` (`~75°`, puerta abierta) en `GRANTED` y `1.0 ms` (`0°`, puerta cerrada) en el resto de estados.

---

## 🧪 Evidencias Experimentales y Validación en Hardware

El funcionamiento del prototipo fue validado tanto en simulación como en laboratorio físico verificando cada estado operativo de la máquina de estados:

| Estado / Prueba | Evidencia Fotográfica | Comportamiento Verificado en Hardware |
| :--- | :---: | :--- |
| **Reposo (`IDLE`)** | ![Estado IDLE](media/images/fig04_estado_idle.jpeg) | Display en `-00`, todos los LEDs indicadores apagados y brazo del servomotor SG90 en `0°` (puerta cerrada). |
| **Captura (`CAPTURE`)** | ![Estado CAPTURE](media/images/fig05_estado_capture.jpeg) | Display en `C-00` al ingresar bits; `LD14` enciende como espejo lógico de `SW0`. |
| **Autorizado (`GRANTED`)** | ![Estado GRANTED](media/images/fig06_estado_granted.jpeg) | Clave `1010` aceptada: display marca `-01`, LED verde (`LD0` + `JA2`) encendido 2 s y servo girado a `~75°`. |
| **Denegado (`DENIED`)** | ![Estado DENIED](media/images/fig07_estado_denied.jpeg) | Clave incorrecta o cupo `15/15`: display muestra `E-00`, LED rojo (`LD1` + `JA3`) encendido 2 s y servo cerrado (`0°`). |
| **Bloqueado (`LOCKED`)** | ![Estado LOCKED](media/images/fig08_estado_locked.jpeg) | Tras 3 fallos: display fijo en `L-00`, LED amarillo (`LD2` + `JA4`) permanente y rechazo de clave regular `1010`. |
| **Modo Admin (`1111`)** | ![Sesión Admin](media/images/fig09_sesion_admin.jpeg) | Clave `1111` (o `BTNR`) desbloquea el sistema: display en `A-01`, `LD15` y LED transparente (`JA7`) encendidos. |
| **Historial (`SW15='1'`)** | ![Consulta Histórica](media/images/fig10_consulta_historial.jpeg) | Con sesión Admin activa y `SW15` arriba, el display muestra el acumulado histórico de ingresos (`00`–`99`). |

### Videos Cortos de Validación Funcional (`media/videos/`)
1. **Video 1 — Ciclo completo de entrada y salida (`20–25 s`):** Ingreso de clave regular `1010` (`-00` → `-01`, apertura del servo a `75°` por 2 s) y pulsación de `B2` para salida (`-01` → `-00` con apertura de puerta).
2. **Video 2 — Bloqueo por tres intentos fallidos (`25–30 s`):** Tres ingresos de `0000` (`E-00` en fallos 1 y 2; salto a `L-00` y LED amarillo en fallo 3) e inmunidad frente a `1010`.
3. **Video 3 — Desbloqueo con Administrador `1111` (`20–25 s`):** Recuperación desde `L-00` ingresando `1111`, encendido de `LD15` + `JA7`, apertura de puerta y cambio de display a `A-01`.
4. **Video 4 — Consulta histórica y cierre de sesión (`25–30 s`):** Activación de `SW15` en modo Admin para visualizar el historial acumulado y cierre de sesión con `BTNL` (`admin_logout`).

---

## ⚖️ Consideraciones Éticas, Sociales y de Salud Pública

- **Privacidad y Minimización de Datos:** El diseño actual no almacena identidades, matrículas ni marcas de tiempo individuales; únicamente mantiene contadores agregados volátiles (`aforo_count` y `total_access`). En caso de escalar el sistema a bitácoras persistentes con identificación de usuario, debe aplicarse consentimiento informado, anonimización, cifrado y políticas explícitas de retención de datos.
- **Impacto en Salud Pública y Accesibilidad:** El control estricto de aforo máximo (`15 personas`) previene el hacinamiento en espacios cerrados y apoya protocolos de seguridad e higiene en laboratorios. Como mejoras futuras de inclusión y accesibilidad, se propone integrar retroalimentación acústica (buzzer piezoeléctrico) para personas con discapacidad visual, pulsadores de mayor tamaño/relieve y autenticación alternativa mediante tarjetas RFID.

---

## ✅ Conclusiones y Trabajo Futuro

Se diseñó, simuló e implementó satisfactoriamente el sistema de control de acceso y aforo para un laboratorio sobre la FPGA **Digilent Basys 3**, verificando el cumplimiento de todos los requisitos funcionales y del desafío adicional en hardware real. La combinación de una FSM de Moore de 6 estados, filtros antirrebote de 20 ms, multiplexación de displays a ~763 Hz y control PWM de 50 Hz demostró ser robusta y determinista.

**Líneas de trabajo futuro:**
- Permitir la actualización dinámica de contraseñas desde una interfaz de administración.
- Incorporar comunicación serial UART hacia una PC para el registro histórico en base de datos y soporte multipuerta.
- Añadir sensores infrarrojos/ultrasónicos de cruce y alertas sonoras mediante buzzer en puerto PMOD.

---

## 📚 Referencias

1. J. Valvano and R. Yerraballi, *"Chapter 5: Finite state machines,"* en *Introduction to Embedded Systems: Interfacing to the ARM Cortex-M Microcontrollers*, 2022, ISBN: 978-1537105727.
2. Digilent Reference, *"Getting started with VHDL: Syntax, programming & modules,"* Jun. 2025.
3. Digilent Reference, *"Basys 3 Reference Manual,"* Jun. 2025.
4. S. A. C. Giraldo, *"Multiplexación display de 7 segmentos con PIC,"* Control Automático Educación, Dic. 2022.
5. J. Mackey, *"How to implement switch debounce: switch bounce explained,"* Pico Technology, Abr. 2025.
6. Tower Pro, *"SG90 Micro Servo Datasheet,"* 2015.

---

## 👥 Créditos

Este proyecto fue desarrollado para el curso **LRT2022 Diseño Digital (Sección 1 — Equipo 2)** por:

- **Jesús Baruj Ruíz Rueda** — `178009`  
  Programa: Ingeniería Biomédica/Nanotecnología e Ingeniería Molecular — Universidad de las Américas Puebla (UDLAP)
- **Santiago Joshua Ruíz Rueda** — `180851`  
  Programa: Ingeniería en Sistemas — Universidad de las Américas Puebla (UDLAP)

---

## 👨‍🏫 Supervisión Académica y Mantenimiento del Repositorio

El proyecto y su implementación técnica fueron desarrollados por los estudiantes listados anteriormente.

El **Dr. César Martínez Torres** funge como asesor académico y mantenedor del repositorio. Sus responsabilidades de mantenimiento pueden incluir:

- Revisar y organizar la documentación para su publicación.
- Responder preguntas sobre el material publicado cuando sea posible.
- Clasificar incidencias reportadas en la documentación o el repositorio.
- Coordinar correcciones y futuras actualizaciones.
- Preservar el proyecto como referencia educativa.

El mantenimiento del repositorio no implica autoría del trabajo original de los estudiantes.

Para preguntas, correcciones o sugerencias:

- GitHub: [cesar-martinez-torres](https://github.com/cesar-martinez-torres)
- Correo electrónico: cesar.martinez@udlap.mx

> [!NOTE]
> El mantenimiento y el soporte se brindan según disponibilidad. Los tiempos de respuesta y futuras actualizaciones no están garantizados.

---

## 📄 Licencia

MIT License

Copyright (c) 2026 Jesús Baruj Ruíz Rueda, Santiago Joshua Ruíz Rueda

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

