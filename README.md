# Calculadora digital en FPGA

**Proyecto final de Sistemas Digitales — Instituto Tecnológico de Las Américas (ITLA)**

Implementación de una calculadora de números enteros mediante Verilog HDL sobre una FPGA **Sipeed Tang Primer 25K Dock**, con un teclado matricial 4×4 como interfaz de entrada y una pantalla LCD 1602 como interfaz de salida.

El procesamiento aritmético, la lectura del teclado y el control de la pantalla se realizan mediante circuitos digitales descritos en Verilog. El diseño no requiere un Arduino ni un microcontrolador externo para ejecutar las operaciones.

## 1. Objetivos

### Objetivo general

Diseñar, simular e implementar una calculadora digital en FPGA mediante una arquitectura modular de hardware.

### Objetivos específicos

- Implementar una unidad aritmética capaz de sumar, restar y multiplicar números enteros.
- Utilizar una máquina de estados finitos para controlar la introducción de operandos y la ejecución de operaciones.
- Desarrollar un controlador de teclado matricial con antirrebote y detección de pulsaciones individuales.
- Convertir valores binarios a decimal mediante el algoritmo Double Dabble.
- Controlar una pantalla LCD 1602 mediante una interfaz paralela de 4 bits.
- Verificar el comportamiento del diseño mediante simulación RTL y un montaje físico.
- Documentar el desarrollo y mantener un historial de versiones mediante Git y GitHub.

## 2. Componentes y herramientas

- **FPGA Tang Primer 25K Dock**: Plataforma de ejecución del circuito digital.
- **Teclado matricial 4×4**: Introducción de números y comandos.
- **LCD 1602 de 16 pines**: Visualización de operaciones y resultados.
- **Potenciómetro de 10 kΩ**: Ajuste del contraste de la LCD.
- **Resistencia de 220 Ω**: Limitación de corriente de la retroiluminación de la LCD.
- **Protoboard y cables de conexión**: Montaje e interconexión de los componentes.

**Software:** Gowin FPGA Designer V1.9.12.01, Icarus Verilog 12.0, Git y GitHub.

**Lenguaje:** Verilog HDL.

## 3. Funcionalidades

- Suma, resta y multiplicación de números enteros.
- Dos operandos de hasta tres dígitos (0 a 999).
- Visualización de resultados positivos, negativos y cero.
- Resultado máximo de las operaciones admitidas: 998001 (999 × 999).
- Introducción de una nueva operación después de obtener un resultado.
- Borrado de la operación actual mediante el teclado.
- Reinicio del sistema mediante el botón de reset de la placa.

La división, los números decimales fraccionarios y las operaciones encadenadas utilizando el resultado anterior como operando no forman parte de esta versión.

### Distribución del teclado

```text
1   2   3   A (+)
4   5   6   B (-)
7   8   9   C (x)
*   0   #   D
```

- `*`: borrar.
- `#`: ejecutar la operación (igual).
- `D`: reservada, sin función en esta versión.

Por ejemplo, para realizar `12 + 34`, se pulsa `1`, `2`, `A`, `3`, `4`, `#`. La pantalla presenta la operación en la primera línea y el resultado en la segunda.

## 4. Arquitectura del sistema

El diseño se divide en siete módulos Verilog. Cada uno cumple una función específica, lo que facilita la depuración y la verificación independiente de los diferentes bloques.

```text
Teclado matricial 4x4
          |
          v
      keypad.v
          | ASCII + key_valid
          v
    calculator.v <--------> alu.v
          |                   Operaciones aritmeticas
          | Operandos, estado y resultado
          v
 calculator_display.v <----> binary_to_bcd.v
          |                   Conversion decimal
          | ASCII, RS, valid / ready
          v
     lcd_driver.v
          | RS, E, D4-D7
          v
       LCD 1602

Los modulos Verilog se integran en top_module.v.
```

### Esquemático RTL

El esquemático RTL generado por Gowin se conserva en la carpeta [`images/`](images/). Representa las interconexiones lógicas entre los bloques del módulo superior y no debe confundirse con el esquema de cableado eléctrico de los periféricos.

## 5. Descripción de los módulos y lógica de funcionamiento

### 5.1. `keypad.v` — Controlador del teclado matricial

Un teclado matricial de 16 teclas utiliza cuatro filas y cuatro columnas, por lo que solo requiere ocho GPIO en lugar de una entrada independiente por tecla.

El controlador recorre las cuatro filas de manera secuencial. En `top_module.v`, la fila activa se lleva a nivel bajo mientras las demás permanecen en alta impedancia. Las columnas disponen de resistencias pull-up; cuando se presiona una tecla de la fila activa, la columna correspondiente pasa a nivel bajo.

Las entradas de las columnas se sincronizan con el reloj mediante dos etapas de registros. Las lecturas de las cuatro filas se agrupan en una palabra de 16 bits, que permite identificar la posición de una tecla.

Con el reloj nominal de 50 MHz, se dedica aproximadamente 1 ms a cada fila y 4 ms a un recorrido completo. Se exigen cinco lecturas consecutivas iguales antes de aceptar un cambio, proporcionando un intervalo de validación de aproximadamente 20 ms. Además, se utiliza un indicador de habilitación (`armed`) que evita generar nuevas pulsaciones mientras una tecla continúa presionada. La detección de varias teclas simultáneas no está contemplada como entrada válida.

Cuando se detecta una pulsación válida, el módulo entrega el carácter ASCII correspondiente mediante `key` y activa `key_valid` durante un ciclo de reloj.

### 5.2. `calculator.v` — Control y máquina de estados finitos

Este módulo administra la entrada de los operandos, la selección de la operación y el almacenamiento del resultado. Los operandos se almacenan en registros de 10 bits, suficientes para representar los números comprendidos entre 0 y 999. Un contador limita la introducción a tres dígitos por operando.

Para construir un número a partir de pulsaciones individuales se utiliza la relación:

```text
N_nuevo = N_anterior × 10 + digito
```

La multiplicación por diez se expresa en Verilog mediante desplazamientos y una suma:

```verilog
(operand_a << 3) + (operand_a << 1) + digit
```

Esto es equivalente a `8N + 2N + digito`. Por ejemplo, al introducir 1, 2 y 5, los valores almacenados sucesivamente son 1, 12 y 125.

La máquina de estados finitos (FSM) se divide en tres estados:

- `S_INPUT_A`: Recibe los dígitos del primer operando y espera una operación válida.
- `S_INPUT_B`: Recibe los dígitos del segundo operando y espera la tecla `#`.
- `S_RESULT`: Conserva el resultado obtenido hasta un nuevo número o un borrado.

```text
Inicio / reset
      |
      v
S_INPUT_A -------> S_INPUT_B -------> S_RESULT
    ^              A, B o C     #         |
    |                                     |
    +---------- Nuevo digito -------------+

En cualquier estado, la tecla * vuelve a S_INPUT_A.
```

- En `S_INPUT_A`, cada dígito válido se agrega al primer operando. La selección de una operación requiere al menos un dígito.
- En `S_INPUT_B`, cada dígito válido se agrega al segundo operando. La tecla `#` ejecuta la operación cuando existe un segundo operando.
- En `S_RESULT`, un nuevo dígito inicia otra operación.

La tecla `*` reinicia los operandos, el resultado, el contador de dígitos y el estado de la máquina. Si el usuario introduce un cuarto dígito, este se ignora.

### 5.3. `alu.v` — Unidad aritmética

La ALU (Arithmetic Logic Unit) es un circuito combinacional que recibe los operandos y un selector de operación de dos bits. No requiere reloj propio.

- `00`: Suma.
- `01`: Resta.
- `10`: Multiplicación.
- `11`: Reservado; salida por defecto igual a cero.

Los operandos se extienden a 21 bits con signo antes de efectuar las operaciones. El resultado se representa mediante un valor con signo en complemento a dos, lo que permite mostrar correctamente las restas negativas.

Un registro con signo de 21 bits puede representar valores desde −1048576 hasta 1048575, por lo que admite el resultado máximo de la calculadora, 998001, sin desbordamiento.

### 5.4. `binary_to_bcd.v` — Conversión binaria a decimal

La ALU trabaja con valores binarios, pero la pantalla LCD necesita caracteres que representen los dígitos decimales. Para realizar esta conversión se utiliza BCD (Binary-Coded Decimal), donde cada dígito decimal ocupa cuatro bits.

Ejemplo para el número 46:

```text
Binario: 101110
BCD:     0100 0110
ASCII:   0x34 0x36
LCD:     46
```

El algoritmo empleado es Double Dabble (Shift-and-Add-3). Antes de incorporar cada bit del número binario, se revisan los dígitos BCD parciales. Si un dígito es mayor o igual que cinco, se le suma tres; a continuación, se desplaza el registro e incorpora el siguiente bit. El proceso se repite para los 21 bits de entrada.

El módulo proporciona siete dígitos BCD en 28 bits. El diseño utiliza tres instancias: una para cada operando y otra para la magnitud del resultado.

### 5.5. `calculator_display.v` — Formato y actualización de pantalla

Este módulo recibe los operandos, el estado de la calculadora, la operación seleccionada y el resultado. Utiliza los conversores BCD para obtener los dígitos y forma las dos líneas de 16 caracteres.

La conversión de un dígito decimal a ASCII se realiza sumando `0x30` al valor BCD. Los ceros innecesarios a la izquierda se sustituyen por espacios. En los resultados negativos se obtiene primero la magnitud del número y luego se incorpora el carácter `-`.

Ejemplos de visualización (los espacios dependen del formato de alineación):

```text
 12 +  34
R:       46

 25 -  50
R:      -25

999 x 999
R:   998001
```

El módulo conserva una copia de las líneas que está transmitiendo y las actualiza únicamente cuando cambia la información. Esta técnica evita enviar continuamente los mismos caracteres y mantiene una imagen coherente durante cada actualización.

Para posicionar el cursor se emplean los comandos `0x80` (primera línea) y `0xC0` (segunda línea). Los caracteres se envían mediante una interfaz de control `valid/ready`: el módulo de visualización solicita una transmisión y espera a que el controlador LCD esté disponible antes de avanzar.

### 5.6. `lcd_driver.v` — Controlador LCD 1602

La pantalla se controla mediante una interfaz paralela de cuatro bits, compatible con el protocolo habitual HD44780. Esta elección reduce la cantidad de GPIO necesarios a seis señales: `RS`, `E` y `D4–D7`.

- `RS = 0`: transmisión de un comando.
- `RS = 1`: transmisión de un carácter.
- `E`: señal de habilitación para que la LCD capture los datos.
- `D4–D7`: bus de cuatro bits; se transmite primero el nibble superior y luego el inferior.
- `RW`: permanece conectado a GND, puesto que el sistema solo realiza escrituras.

Una máquina de estados controla la espera de encendido, la secuencia de inicialización, el establecimiento de datos, el pulso de habilitación y las pausas entre transmisiones. Los tiempos se generan mediante contadores derivados del reloj de la FPGA.

El diseño utiliza tiempos conservadores de comunicación. Por ello, la actualización completa de las dos líneas puede tardar aproximadamente 340 ms en la implementación inicial. No se realiza la lectura de la bandera de ocupado de la LCD.

### 5.7. `top_module.v` — Integración del sistema

Es el módulo superior del proyecto. Instancia y conecta el teclado, la calculadora, el controlador de visualización y el controlador LCD. La ALU y los conversores BCD se instancian dentro de sus módulos correspondientes.

También implementa el control de las filas del teclado y adapta la polaridad del botón de reset al reset activo en bajo (`rst_n`) utilizado internamente.

El archivo de restricciones físicas (`.cst`) asigna las señales del módulo superior a pines reales de la FPGA. El archivo de restricciones temporales (`.sdc`) define el reloj nominal de 50 MHz, equivalente a un período de 20 ns.

## 6. Conexiones eléctricas

### LCD 1602

- **Pin 1 (VSS):** GND común.
- **Pin 2 (VDD):** 5 V.
- **Pin 3 (VO):** Terminal central del potenciómetro.
- **Pin 4 (RS):** FPGA L5.
- **Pin 5 (RW):** GND.
- **Pin 6 (E):** FPGA K5.
- **Pin 7–10 (D0–D3):** Sin conectar.
- **Pin 11 (D4):** FPGA K11.
- **Pin 12 (D5):** FPGA L11.
- **Pin 13 (D6):** FPGA E11.
- **Pin 14 (D7):** FPGA E10.
- **Pin 15 (A):** 5 V mediante resistencia de 220 Ω.
- **Pin 16 (K):** GND.

Los extremos del potenciómetro de contraste se conectan a 5 V y GND, y su terminal central al pin VO. La FPGA y la LCD deben compartir una referencia de tierra.

**Precaución:** los GPIO de la FPGA trabajan con niveles de 3,3 V. Nunca se deben aplicar 5 V a sus entradas. Para reproducir el montaje con otra LCD, debe verificarse que su controlador acepte los niveles de entrada de 3,3 V con alimentación de 5 V; de lo contrario, se requiere un adaptador de niveles adecuado. Realizar las conexiones con la alimentación desconectada.

### Teclado matricial

- **R1:** `rows[0]` → FPGA `C11`.
- **R2:** `rows[1]` → FPGA `B11`.
- **R3:** `rows[2]` → FPGA `D11`.
- **R4:** `rows[3]` → FPGA `G11`.
- **C1:** `cols[0]` → FPGA `C10`.
- **C2:** `cols[1]` → FPGA `B10`.
- **C3:** `cols[2]` → FPGA `D10`.
- **C4:** `cols[3]` → FPGA `G10`.

Las columnas utilizan pull-up a 3,3 V según la configuración de restricciones. El teclado es pasivo y no requiere una alimentación independiente. El orden de su conector debe verificarse, ya que puede variar según el fabricante.

### Reloj y reset

- **`clk`:** pin `E2`, Reloj nominal de 50 MHz.
- **`reset_btn`:** pin `H11`, Botón de reinicio S1.

Las asignaciones anteriores corresponden a la configuración establecida durante el desarrollo. Para reproducir el diseño, consultar los archivos de restricciones del repositorio y la serigrafía de la placa, y comprobar que las conexiones coincidan con la revisión de hardware utilizada.

## 7. Desarrollo y metodología

El proyecto se desarrolló de manera incremental:

1. Creación del proyecto de Gowin y configuración del repositorio Git.
2. Implementación del controlador LCD y de un módulo inicial de prueba para mostrar caracteres.
3. Desarrollo del controlador de teclado e integración con la LCD.
4. Implementación de la ALU y de la máquina de estados de la calculadora.
5. Desarrollo de la conversión BCD y del formato de visualización.
6. Integración definitiva de los siete módulos en el diseño superior.
7. Simulación RTL del núcleo matemático y de la interfaz de visualización con Icarus Verilog.
8. Configuración de pines, restricciones temporales, síntesis, Place & Route y generación del bitstream.
9. Programación de la FPGA, montaje físico y comprobación inicial de funcionamiento. Durante el montaje se corrigió la orientación del conector del teclado.

Git y GitHub permitieron registrar los avances de forma independiente, conservar versiones anteriores y mantener el código y las pruebas en un mismo repositorio.

## 8. Verificación mediante simulación

Se desarrollaron dos testbenches que permiten comprobar el funcionamiento de diferentes partes del sistema sin necesidad de conectar físicamente los periféricos.

### Pruebas del núcleo matemático (`tb_calculator.v`)

El testbench genera pulsaciones ASCII y verifica automáticamente el resultado de la ALU y la máquina de estados.

- **12 + 34:** esperado 46; obtenido 46. **PASS.**
- **25 − 50:** esperado −25; obtenido −25. **PASS.**
- **999 × 999:** esperado 998001; obtenido 998001. **PASS.**
- **999 + 999:** esperado 1998; obtenido 1998. **PASS.**
- **0 × 999:** esperado 0; obtenido 0. **PASS.**
- **25 − 25:** esperado 0; obtenido 0. **PASS.**
- **1234 + 1 (se ignora el cuarto dígito):** esperado 124; obtenido 124. **PASS.**
- **Borrado y reinicio lógico:** esperado Estado inicial; obtenido Estado inicial. **PASS.**

**Resultado: 8 pruebas exitosas de 8; 0 fallidas.**

Salida de la simulación:

```text
--- PRUEBAS CALCULADORA ---
PASS: esperado=46 obtenido=46
PASS: esperado=-25 obtenido=-25
PASS: esperado=998001 obtenido=998001
PASS: esperado=1998 obtenido=1998
PASS: esperado=0 obtenido=0
PASS: esperado=0 obtenido=0
PASS: esperado=124 obtenido=124
PASS: Reinicio correcto
----------------------------
Pruebas exitosas: 8
Pruebas fallidas: 0
```

### Pruebas de visualización (`tb_display.v`)

Este testbench entrega operandos y resultados conocidos al módulo de visualización y registra los comandos y caracteres enviados hacia la interfaz LCD. Se comprobó el arranque en cero, la suma 12 + 34, la resta 25 − 50 y la multiplicación 999 × 999.

Durante el desarrollo se ajustó la secuencia de inicialización del testbench para reproducir el arranque en cero antes de introducir una operación. Con esta secuencia se observaron correctamente los valores BCD, los símbolos y las líneas de salida.

Esta prueba verifica el formato de datos RTL, no los tiempos eléctricos reales del bus LCD ni el circuito sintetizado a nivel de puertas.

### Cómo reproducir las simulaciones

Desde la raíz del repositorio, utilizando Git Bash e Icarus Verilog:

```bash
iverilog -g2012 -s tb_calculator -o simulation/calc_test.out src/alu.v src/calculator.v simulation/tb_calculator.v && vvp simulation/calc_test.out
```

```bash
iverilog -g2012 -s tb_display -o simulation/test.out src/binary_to_bcd.v src/calculator_display.v simulation/tb_display.v && vvp simulation/test.out
```

Los testbenches son archivos de simulación y no deben seleccionarse como módulos superiores del proyecto de síntesis.

## 9. Implementación en Gowin

1. Clonar o descargar el repositorio.
2. Abrir el archivo `Calculadora_FPGA.gprj` en Gowin FPGA Designer.
3. Comprobar la configuración de la Tang Primer 25K Dock: familia GW5A, dispositivo GW5A-25 versión A y encapsulado MBGA121N.
4. Establecer `top_module` como módulo superior y verificar la inclusión de los archivos `.v`, `.cst` y `.sdc`.
5. Ejecutar **Run All** para realizar síntesis, Place & Route y generación del bitstream.
6. Abrir Gowin Programmer y seleccionar el archivo `.fs` generado en la carpeta de implementación.
7. Programar la FPGA en SRAM para las pruebas iniciales.
8. Con la alimentación desconectada, realizar el cableado de los periféricos de acuerdo con las conexiones descritas en la sección 6.
9. Alimentar el montaje, volver a programar la FPGA si es necesario, accionar el reset y ajustar el contraste de la LCD.

La programación en SRAM es volátil: el diseño debe cargarse nuevamente después de desconectar la alimentación, salvo que se configure posteriormente el arranque desde memoria no volátil.

### Advertencias de síntesis

El flujo de compilación completo terminó sin errores reportados. Gowin emitió dos advertencias `NL0002` relativas a las instancias `conv_b` y `conv_result` de `binary_to_bcd`. Las simulaciones RTL comprobaron la conversión del segundo operando y del resultado, y el montaje físico inicial funcionó. No obstante, no se ha determinado la causa exacta de estas advertencias mediante inspección de la netlist o simulación posterior a la síntesis.

## 10. Evidencias del montaje físico

Las evidencias gráficas se conservan por separado en la carpeta [`images/`](images/):

- Fotografía general del montaje de la calculadora.
- Fotografía de una operación visualizada en la pantalla LCD.
- Captura del esquemático RTL generado por Gowin.

El montaje inicial confirmó el funcionamiento de la entrada mediante teclado y la visualización de operaciones en la LCD. La lista de pruebas de la sección 8 recoge exclusivamente las ocho pruebas automatizadas del núcleo matemático; no debe interpretarse como un registro de ocho pruebas físicas independientes.

## 11. Estructura del repositorio

```text
Calculadora-FPGA/
├── README.md
├── .gitignore
├── Calculadora_FPGA.gprj
├── src/
│   ├── top_module.v
│   ├── keypad.v
│   ├── calculator.v
│   ├── alu.v
│   ├── binary_to_bcd.v
│   ├── calculator_display.v
│   ├── lcd_driver.v
│   ├── calculator.cst
│   └── calculator.sdc
├── simulation/
│   ├── tb_calculator.v
│   └── tb_display.v
└── images/
    (fotografías del montaje, resultado y esquemático RTL)
```

Los archivos temporales, resultados de simulación y archivos de implementación generados por las herramientas se excluyen mediante `.gitignore`. Pueden regenerarse a partir del código fuente.

## 12. Conclusiones y posibles mejoras

El proyecto demuestra cómo implementar un sistema digital completo mediante lógica programable, combinando circuitos combinacionales, registros, máquinas de estados, temporización, protocolos de comunicación y conversión de formatos numéricos.

La arquitectura modular permitió desarrollar y comprobar las distintas funciones de forma progresiva antes de integrarlas en la FPGA. Las simulaciones del núcleo matemático superaron los ocho casos previstos, y las pruebas de visualización confirmaron la representación de resultados positivos y negativos. El montaje físico inicial permitió utilizar el teclado y visualizar operaciones en la LCD.

Como posibles mejoras futuras se contemplan la división entera con manejo de división por cero, operaciones encadenadas, una mayor cantidad de dígitos, una actualización más rápida de la pantalla y testbenches adicionales para verificar de manera independiente el escaneo del teclado y la temporización del controlador LCD.

El resultado es una calculadora digital implementada mediante hardware descrito en Verilog y una interfaz de usuario física, que integra los principales conceptos estudiados en Sistemas Digitales.
