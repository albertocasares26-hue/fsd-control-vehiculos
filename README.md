# Perfil de velocidad limitado por adherencia — Formula Student Driverless

## Resumen
Se trata de un proyecto en el que se simula un vehículo eléctrico autónomo basado en los vehículos de la competición Formula Student Driverless. El vehículo está modelado mediante el modelo de bicicleta en MATLAB. El aspecto en el que se ha elegido profundizar es el **perfil de velocidad limitado por adherencia**: en lugar de circular a una velocidad constante en las diferentes pruebas a las que se enfrenta el vehículo, el coche calcula en cada punto del circuito la velocidad máxima que permite el agarre del neumático, consiguiendo así que realice las pruebas en menos tiempo.

Para estimar este límite de adherencia se han implementado cuatro **modelos de adherencia** (elipse de adherencia combinada, sensibilidad a la carga, deriva con saturación y neumático Pacejka), comparados en 22 simulaciones con dos neumáticos distintos.

En comparación con el modelo base del que se ha partido, el perfil reduce el tiempo de vuelta del autocross un 56 % y el del skidpad un 57 %, sin salidas de pista. Los modelos de adherencia hacen el perfil de velocidad algo más conservador, a cambio de mejorar el seguimiento de la trayectoria y el margen de frenada. Al final del documento se justifica la configuración elegida para la competición.

El perfil de velocidad consigue que el coche vaya mucho más rápido, por lo que se ha decidido hacer una pequeña mejora en el estimador de estado (EKF). En el simulador, la única prueba que lo utiliza es la prueba de la frenada de emergencia, ya que es la única en la que se tienen sensores con ruido y por tanto la que reproduce cómo funcionaría un coche real que nunca conoce su posición exacta. Con el diseño original, el EKF no era lo suficientemente fiable con el perfil implementado. 


## Contexto del proyecto
Este proyecto se ha desarrollado en la asignatura Sistemas de Control de Vehículos (Universidad de Málaga). El vehículo se evalúa en la competición UMA-FSD, inspirada en las pruebas dinámicas de la Formula Student Driverless, donde puntúan el tiempo total y las penalizaciones por salidas de pista o colisiones. Las pruebas, y la simulación del código que corresponde a cada una, son:

| Prueba | Simulación | Descripción |
|---|---|---|
| Aceleración | E1 | Aceleración máxima durante 75 m seguida de una frenada que debe completarse en menos de 25 m (límite a los 100 m) |
| Skidpad | E2 | 2,5 vueltas a una trayectoria circular (diámetro interior 15,25 m, carril de 3 m); solo se cronometra la 2ª vuelta |
| Autocross | E3 | Una vuelta a un circuito delimitado por conos |
| ADAS | E4 y E5 | Seguimiento de un vehículo líder con ACC (E4) y autocross con estimador de estado (EKF con GPS + IMU) y frenado de emergencia por TTC ante un obstáculo (E5) |

El **modelo base** es el simulador construido durante las prácticas P1-P5: un modelo dinámico de bicicleta (`pasoDinamico`) con estado [X, Y, ψ, vx, vy, r] y entradas [Fx, δ], con neumático lineal saturado por eje y cargas normales estáticas (sin transferencia de carga). Incluye un control de velocidad PI, un ACC para el seguimiento del líder, seguimiento de trayectoria con Pure Pursuit en el autocross (en el skidpad el volante va fijo), un estimador de estado EKF que fusiona GPS e IMU y un frenado de emergencia por TTC. En este modelo base las velocidades de referencia se fijan a mano (velocidad de crucero y punto de frenada en la aceleración, velocidad constante en el resto de pruebas), sin tener en cuenta el agarre disponible; ese es el punto de partida que mejora este proyecto.

## Motivación
En el modelo base se partía de una velocidad de referencia fija para cada una de las pruebas, introducida a mano. Esta velocidad no tiene en cuenta cómo es el circuito: es la misma en una recta que en una curva cerrada, por lo que obliga a elegir entre ir rápido o ir seguro.

Por ejemplo, en el autocross el coche circula a 8 m/s durante toda la vuelta, que tarda 26,3 s. Con esa velocidad el coche desaprovecha el agarre del neumático, ya que en las rectas y en las curvas amplias podría ir mucho más rápido sin perder adherencia. Pero si se sube la velocidad fija para ganar tiempo, el coche llega demasiado rápido a las curvas cerradas y, al ser un vehículo subvirador, se abre y se sale de la pista, lo que conlleva penalizaciones. Además, ese valor hay que ajustarlo a mano para cada circuito, y en la competición final el circuito es desconocido de antemano.

Para solucionar este problema se ha implementado un **perfil de velocidad**. Consiste en calcular, para cada punto del circuito, la velocidad máxima a la que el coche puede pasar sin superar el límite de adherencia. Cuando se encuentra en una curva, la velocidad viene dada por la aceleración lateral máxima que admite el neumático y por la curvatura κ de la trayectoria:

$$v_{max} = \sqrt{\frac{a_{y,max}}{|\kappa|}}$$

A partir de ahí, se ha completado el perfil respetando la aceleración y la frenada máximas. De esta forma, el coche consigue frenar a tiempo antes de cada curva a la que se enfrenta y acelerar al salir de ella. Así se adapta la velocidad automáticamente a cualquier circuito, sin ajustes manuales.

De todas formas, el perfil solo es tan bueno como la estimación del límite de adherencia en la que se basa. Por eso, suponer un coeficiente de adherencia μ fijo, tal y como hacía el modelo inicial, es una gran simplificación. En la realidad, el agarre disponible del neumático se reparte entre frenar y girar, el coeficiente de adherencia disminuye ligeramente al aumentar la carga sobre el neumático y la fuerza lateral depende del ángulo de deriva. Debido a esto, el proyecto no se limita a implementar el perfil, sino que estudia cómo cambia al estimar el límite de adherencia con modelos más realistas del neumático.

## Revisión de la literatura
**Formula Student Driverless.** Las pruebas dinámicas y sus dimensiones (aceleración de 75 m, skidpad con círculos interiores de 15,25 m de diámetro y carril de 3 m, autocross y trackdrive) están definidas en la normativa oficial de Formula Student [1]. Como referencia de un sistema completo en esta competición, el equipo AMZ Driverless de la ETH Zúrich describe la arquitectura de su coche autónomo (percepción, estimación y control) para correr en circuitos desconocidos de antemano [2], que es también la situación de la competición final de este proyecto.

**Perfil de velocidad.** En la planificación de movimiento de vehículos autónomos es habitual separar el problema en dos partes: la trayectoria geométrica y la velocidad con la que se recorre [3]. Kapania, Subosits y Gerdes [4] proponen calcular el perfil de velocidad de tiempo mínimo sobre una trayectoria fija mediante una integración hacia delante y hacia atrás sujeta a los límites de fricción del neumático. Este es el esquema que sigue `perfilVelocidad.m`: velocidad máxima en curva a partir de la curvatura, una pasada hacia delante limitada por la aceleración y otra hacia atrás limitada por la frenada. Heilmeier et al. [10] aplican el mismo esquema hacia delante y hacia atrás en un coche de carreras autónomo real, teniendo en cuenta que los límites de aceleración longitudinal y lateral dependen de la velocidad.

**Modelos del límite de adherencia.** Milliken y Milliken [5] introducen el diagrama g-g, que representa la combinación de aceleraciones longitudinal y lateral que puede dar el vehículo; es la base de la elipse de adherencia combinada, y su análisis de la transferencia de carga sustenta el modelo de sensibilidad a la carga. Pacejka [6] es la referencia de la mecánica del neumático: en su obra se desarrollan la Fórmula Mágica (Magic Formula), el modelo de cepillo (brush) para la fuerza lateral en función del ángulo de deriva y la dependencia del coeficiente de adherencia con la carga vertical.

**Neumático real.** Los coeficientes de Pacejka del neumático real proceden de Harsh y Shyrokau [7], que parametrizaron la Fórmula Mágica de neumáticos de Formula Student a partir de ensayos en pista realizados en TU Delft. Los datos del vehículo necesarios para el modelo de sensibilidad a la carga (altura del centro de gravedad y vía) se han tomado de la tesis de Harsh [8], sobre el coche de Formula Student de TU Delft al que corresponde ese neumático.

**Modelo base.** El seguimiento de trayectoria del modelo base usa el algoritmo Pure Pursuit [9]. Con la implementación de la pequeña mejora del estimador de estado, se usa un filtro de Kalman extendido (EKF), que combina GPS e IMU. El filtro de Kalman fue propuesto por Kalman [11] para sistemas lineales, y su extensión a sistemas no lineales gracias a la linealización del modelo en cada paso que se describe en Thrun, Burgard y Fox [12]. La mejora del estimador de este proyecto parte de esa formulación.

## Modelos de adherencia implementados
El perfil de velocidad se calcula en la función de MATLAB `perfilVelocidad.m`, que recibe todos los modelos que se quieren activar (`modelos.elipse`, `modelos.sensibilidad`, `modelos.deriva`). Cada uno de estos modelos tiene su propia función y se puede usar en el perfil de velocidad tanto por separado como combinado con los demás. Por el contrario, si no se activa ninguno de los modelos, el perfil usa el mismo límite de agarre que la planta del modelo base: el agarre de cada eje con cargas estáticas, con el límite lateral fijado por el eje de menor rozamiento y el longitudinal por la suma de los dos ejes.

El perfil lo que hace es indicar la velocidad máxima en cada punto, pero el vehículo no puede pasar de una velocidad a otra al instante: el controlador tarda aproximadamente 0,3 s en llegar a la frenada máxima. Por eso se ha decidido añadir un tiempo de anticipación, denominado `t_ant`. Lo que hace el coche es mirar el perfil desde su posición hasta la distancia que recorrerá en ese tiempo y tomar como referencia la velocidad mínima de ese tramo. Si no se implementa este tiempo de anticipación, el vehículo frena tarde y llega pasado a las curvas cerradas del autocross, saliéndose hasta 6 metros de la trazada que debe seguir. Al frenar antes de la curva evita salirse de la trayectoria; el inconveniente es que no acelera hasta que está saliendo de la curva, pero es preferible que el coche siga una buena trayectoria a que se salga en una curva. Se ha elegido que el tiempo de anticipación sea 0,3 s, ya que es el mínimo con el que funciona. Con este método cualquier valor a partir de 0,3 s es válido, lo que lo hace más robusto en un circuito desconocido, a cambio de unos 0,5 s más por vuelta que si se mirara un único punto por delante. Esta lógica está en `velocidadPerfil.m`, que usan `simularE3` y `simularE5`.

Desde el programa principal se ha llamado al perfil de velocidad en diferentes simulaciones con dos tipos de neumáticos. El primero ha sido el neumático que se da de base en el modelo del vehículo (μ = 1,425 delante y 1,5 detrás; rigidez de deriva de 35 000 y 50 000 N/rad), y el segundo, un neumático real de Formula Student cuyos coeficientes de Pacejka proceden de ensayos en pista [7] (μ ≈ 1,66 y Cα ≈ 33 350 N/rad en los dos ejes). Se ha decidido usar un neumático real del que se conocen todos los coeficientes de Pacejka para poder implementar correctamente el modelo de neumático de Pacejka, que se explica a continuación. 

**¿Cómo se configura el perfil de velocidad?**

Los datos con los que se quiere realizar cualquier simulación se eligen al principio de `principal.mlx`. Para seleccionar un neumático u otro se ha implementado un interruptor de neumático, en el que se elige `datos_neumatico = 'base';` o `datos_neumatico = 'neumatico_real';`. Los modelos se eligen en el bloque CONFIGURACIÓN DE LA SIMULACIÓN. Para que se use el perfil de velocidad, `usar_perfil` debe valer `true`; si vale `false`, se usa el modelo base. Los modelos que se quieren usar en cada simulación se indican en el struct `modelos`, por ejemplo `modelos = struct('elipse', true, 'sensibilidad', true, 'deriva', 'pacejka');`. Con `modelos = struct();` se usa el perfil sin ningún modelo, es decir, el coche adapta la velocidad a cada punto del circuito, pero estima el límite de agarre de la forma más simple: μ fijo, cargas estáticas y agarre lateral y longitudinal independientes. El procedimiento completo de ejecución se explica en el apartado "Cómo ejecutarlo".

### 1. Elipse de adherencia combinada
El agarre total del neumático se reparte entre acelerar, frenar o girar, por lo que lo que se usa en una dirección no se puede usar en las otras, ya que no se encuentra disponible [5]. Esto se representa mediante una elipse:

$$\left(\frac{a_x}{a_{x,lim}}\right)^2 + \left(\frac{a_y}{a_{y,lim}}\right)^2 \le 1$$

Si se despeja, la aceleración longitudinal que queda disponible cuando ya se usa una aceleración lateral $a_y$ es:

$$a_{x,max} = a_{x,lim}\sqrt{1 - \left(\frac{a_y}{a_{y,lim}}\right)^2}$$

Los semiejes de la elipse son los límites puros del coche con cargas estáticas. El lateral es $a_{y,lim} = g \cdot \min(\mu_d, \mu_t)$: en una curva estacionaria los dos ejes trabajan en la misma proporción, así que el eje con menos rozamiento se satura primero y fija el límite de todo el coche. El longitudinal es $a_{x,lim} = (\mu_d F_{zd} + \mu_t F_{zt})/m$, la suma del agarre de los dos ejes, suponiendo un reparto ideal de frenada (los dos ejes llegan a su límite a la vez). Como los dos límites no son iguales, la curva es una elipse y no un círculo.

La función `elipseAdherencia(ay, p, modo)` calcula ese valor. El modo distingue la tracción, que usa la pasada hacia delante del perfil, y la frenada, que usa la pasada hacia atrás.

El modelo que se está explicando solo actúa donde se frena o acelera a la vez que se está realizando un giro, es decir, el modelo se utiliza en los momentos en los que el vehículo está realizando una entrada o salida de una curva. Mientras que, durante una recta, en la que se está haciendo un proceso de aceleración sin realizar ningún tipo de giro por lo que no hay ningún tipo de aceleración lateral, el modelo no cambia, el modelo tampoco actúa en el skidpad, donde se realiza una curva a velocidad constante, sin aceleración longitudinal.

El modelo de la elipse se activa realizando `modelos = struct('elipse', true);`, sin necesidad de añadir ningún parámetro adicional.

### 2. Sensibilidad a la carga del neumático
El coeficiente de adherencia de un neumático es sensible a la carga vertical que está soportando: al aumentar esta carga, el coeficiente disminuye ligeramente [6]. Cuando la carga es estática esto no ocurre, por lo que el modelo no tiene efecto, mientras que al girar, frenar o acelerar la carga se transfiere entre ruedas. Esto hace que la rueda con más carga gane menos agarre del que pierde la menos cargada, y el eje en conjunto agarra menos.

La ley física usada para el desarrollo de este modelo se basa en la ecuación que define la adherencia en función de la carga vertical. Esta ecuación viene definida como:

$$\mu(F_z) = \mu_0\left(1 - k_\mu\,\frac{F_z - F_{z0}}{F_{z0}}\right)$$

Donde $F_{z0} = m\,g/4$ define la carga de cada rueda en reposo. La transferencia de carga lateral es $\Delta F_z = m\,a_y\,h_{cg}/via$ y, por último, queda por definir la transferencia de carga longitudinal, $\Delta F_z = m\,a_x\,h_{cg}/L$.

La función `sensibilidad.m` realiza el cálculo de la transferencia de carga lateral (en cada eje) y longitudinal (entre los ejes) y, con la ley de `muCarga.m`, se obtiene el límite resultante. Los datos del vehículo son la altura del centro de gravedad (0,3 m) y la vía (1,2 m) del coche de TU Delft (el vehículo del que se han sacado los datos del neumático real) [8]. El reparto de la transferencia lateral entre ejes (`lltd = 0,5`) es un valor supuesto. La sensibilidad kμ vale 0,084 con el neumático real, obtenida de su coeficiente de Pacejka pDy2 [7]. El neumático base no trae ese dato, así que se ha supuesto kμ = 0,12.

Este modelo es el único que realiza cambios en la frenada durante una recta. Con el neumático real, reduce el límite lateral un 5,2 % y el de frenada un 3,3 %.

Para poder usar el modelo es necesario activar `modelos = struct('sensibilidad', true);`. Para que el modelo funcione de forma correcta necesita los siguientes parámetros: `p.h_cg`, `p.via`, `p.lltd` y `p.k_mu`. Estos parámetros están definidos en los dos bloques que se han realizado del neumático, es decir, se pueden encontrar tanto en el bloque del neumático base como en el del neumático real. kμ se calcula automáticamente según el neumático elegido en `datos_neumatico`.

### 3. Deriva con saturación (modelo de cepillo)
En un neumático, la fuerza lateral no salta de golpe al máximo de su capacidad: crece conforme aumenta el ángulo de deriva y se va saturando de forma suave. El modelo de cepillo (*brush*) [6] describe esta curva con la misma pendiente inicial (rigidez de deriva Cα) y el mismo máximo (μ·Fz) que el neumático lineal saturado del modelo base:

$$F_y = C_\alpha\,\alpha - \frac{C_\alpha^2}{3F_{max}}\,\alpha^2 + \frac{C_\alpha^3}{27F_{max}^2}\,\alpha^3$$

válida hasta el ángulo de saturación $\alpha_{sl} = 3F_{max}/C_\alpha$.

La función de MATLAB `neumaticoDerivabrush(alpha, Fz, mu, C)` calcula la curva de cada eje. Cuando se aplica este modelo al perfil, el ángulo de deriva permitido en curva se limita a 6° y el límite lateral se reduce en la fracción del pico que da el neumático a ese ángulo, $f = F_y(6°)/F_{max}$. Manda el eje con menor fracción.

Cuando se usa este modelo con el neumático real, f = 0,946, es decir, el límite lateral baja un 5,4 %. Con el neumático base, en cambio, el efecto es menor (f = 0,986); esto se debe a que, cuando el eje trasero llega a los 6°, ya se ha saturado.

Para poder usar este modelo de adherencia hay que poner `modelos = struct('deriva', 'brush');`. El ángulo de deriva máximo se cambia en `opc_perfil.alpha_max`, que por defecto vale 6° (`6*pi/180`). Esta función es válida para los dos neumáticos, ya que simplemente coge los datos que necesita.

### 4. Neumático Pacejka
La fórmula mágica de Pacejka [6] es el modelo empírico de neumático más usado. Reproduce la curva medida de fuerza lateral frente a deriva, incluido el pico y la ligera caída posterior:

$$F_y = D\,\sin\!\Big(C\,\arctan\big(B\alpha - E\,(B\alpha - \arctan(B\alpha))\big)\Big)$$

donde D = μ·Fz es el pico, C la forma de la curva, E la curvatura cerca del pico y B se ajusta para que la rigidez inicial sea Cα.

La función de MATLAB `modeloDerivaPacejka(alpha, Fz, tir)` evalúa la curva con los coeficientes del neumático real [7]. En el perfil se usa igual que el modelo de deriva de cepillo, con el mismo límite de 6°.

Cuando el ángulo de deriva tiene el valor del límite (6°), Pacejka da el 91,4 % del pico de fuerza (f = 0,914). Es el modelo de deriva más conservador, ya que el modelo de cepillo, con la misma rigidez y el mismo pico, llega antes a su máximo y por eso es más optimista.

Para activar el modelo de neumático de Pacejka hay que poner `modelos = struct('deriva', 'pacejka');`. También hay que tener en cuenta que, como se ha comentado anteriormente, en el proyecto se ha introducido un neumático real para poder usar este modelo, solo se puede usar con los parámetros del neumático real, ya que del neumático base no se tienen suficientes datos. Dicho esto, también se quiere hacer énfasis en que se ha preferido usar un neumático real, ya utilizado en la competición, antes que poner datos inventados. Por eso, en `principal.mlx` debe ponerse `datos_neumatico = 'neumatico_real';`, para obtener los coeficientes del neumático (`p.tir`). Es alternativo al modelo de cepillo: `modelos.deriva` admite `'brush'` o `'pacejka'`, pero no los dos a la vez.

## Estructura del repositorio

    fsd-control-vehiculos/
    ├── README.md
    ├── codigo/                  Código MATLAB del proyecto
    ├── resultado_graficas1/     Gráficas sim00-sim08 (neumático base)
    ├── resultado_graficas2/     Gráficas sim09-sim14 y sim12_ekf (neumático real)
    └── resultado_graficas3/     Gráficas sim15-sim21 (neumático real)

### `codigo/`
Todos los archivos deben estar en la misma carpeta que `principal.mlx` (ver "Cómo ejecutarlo").

| Grupo | Archivo | Qué hace |
|---|---|---|
| **Programa principal** | `principal.mlx` | Ejecuta las cinco pruebas (E1-E5) con la configuración elegida y guarda los resultados |
| **Planta** | `pasoDinamico.m` | Modelo dinámico de bicicleta usado en todas las simulaciones |
| | `pasoCinematico.m` | Modelo cinemático de bicicleta, para comparar en el skidpad (E2) |
| | `pasoLongitudinal.m` | Modelo solo longitudinal de la práctica P1; se conserva como referencia (E1 usa ahora `pasoDinamico`) |
| | `pasoDinamicoReal.m` | Planta con transferencia de carga y sensibilidad μ(Fz) (`p.sens = true`); no se usa en las simulaciones, queda como base del trabajo futuro (ver "Limitaciones") |
| **Simuladores** | `simularE1.m` … `simularE5.m` | Simulación de cada prueba |
| | `generarPista.m` | Genera el circuito cerrado del autocross (el de la P4): línea central y posición de los conos de cada lado |
| | `liderVel.m` | Velocidad del vehículo líder en el ACC (E4) |
| | `errorLateral.m` | Distancia del coche a la línea central |
| | `informarVueltas.m` | Muestra en la consola el tiempo de la 2.ª vuelta del skidpad y avisa si el coche se sale del carril |
| **Control** | `controlVelocidadSimple.m` | Control PI de velocidad |
| | `controlLongitudinal.m` | ACC (seguimiento del líder) |
| | `controlLateral.m` | Pure Pursuit |
| | `buscarPuntoAdelante.m` | Punto de anticipación de Pure Pursuit |
| | `frenadoEmergencia.m` | Frenado de emergencia por TTC |
| **Perfil de velocidad** | `perfilVelocidad.m` | Calcula el perfil con los modelos de adherencia activos |
| | `velocidadPerfil.m` | Velocidad de referencia en cada instante (anticipación `t_ant`) |
| | `geometriaPista.m` | Distancia recorrida y curvatura a partir de los puntos del circuito |
| **Modelos de adherencia** | `elipseAdherencia.m` | Modelo 1: elipse de adherencia combinada |
| | `sensibilidad.m`, `muCarga.m` | Modelo 2: sensibilidad a la carga y ley μ(Fz) |
| | `neumaticoDerivabrush.m` | Modelo 3: deriva con saturación (cepillo) |
| | `modeloDerivaPacejka.m` | Modelo 4: Fórmula Mágica de Pacejka |
| | `test_elipseAdherencia.m` | Prueba del modelo de la elipse (se ejecuta a mano) |
| **Estimación** | `sensores.m` | Medidas simuladas del GPS y la IMU, con ruido |
| | `estimadorEstado.m` | EKF mejorado (ver "Mejora del estimador") |
| | `estimadorEstadoP5.m` | EKF original de la P5, solo para la comparación |
| | `comparaEstimador.m` | Compara los dos EKF en vuelta completa |
| **Animaciones** | `animarSim.m` | Anima una prueba de una simulación guardada |
| | `animarE1.m` … `animarE5.m` | Animación de cada prueba (las llama `animarSim`) |

### Carpetas de gráficas
Una subcarpeta por simulación (`simNN`), con una imagen por prueba: `simNN_prueba_que-muestra.png` (por ejemplo, `sim00_E1_velocidad.png`). La configuración de cada simulación está en las tablas de "Resultados frente al modelo base". La carpeta `sim12_ekf` contiene además la comparación de estimadores (`sim12_ekf_E5_comparacion-estimador.png`).

## Cómo ejecutarlo

### Requisitos
- MATLAB con soporte para Live Scripts (`.mlx`).
- Descargar el repositorio y trabajar dentro de la carpeta `codigo/`, que contiene `principal.mlx` y todos los archivos `.m` que necesita (o añadir esa carpeta al *path* de MATLAB).

### 1. Elegir la configuración
Toda la configuración está al principio de `principal.mlx`, en dos bloques:

**Interruptor de neumático**
- `datos_neumatico = 'base';`: neumático de las prácticas.
- `datos_neumatico = 'neumatico_real';`: neumático real de Formula Student [7].

**CONFIGURACIÓN DE LA SIMULACIÓN**

| Variable | Qué hace | Valor por defecto |
|---|---|---|
| `nombre_sim` | Nombre con el que se guardan los resultados | `'sim12_ekf'` |
| `usar_perfil` | `true`: usa el perfil de velocidad. `false`: modelo base (velocidades fijas de las prácticas) | `true` |
| `modelos` | Modelos de adherencia activos (ver apartado "Modelos de adherencia implementados") | `struct('sensibilidad', true)` |
| `opc_perfil` | `k_seg`: factor de seguridad sobre el agarre (1 = 100 %). `alpha_max`: ángulo de deriva máximo de los modelos de deriva | `struct('k_seg', 1, 'alpha_max', 6*pi/180)` |
| `t_ant` | Anticipación [s] con la que el coche mira el perfil por delante en el autocross. No conviene bajar de 0,3 s: con menos, el coche llega pasado a las curvas cerradas | `0.3` |
| `margen_E1` | Distancia [m] antes del límite de frenada en la que el perfil de la aceleración detiene el coche | `2` |
| `t_ant_E5` | Anticipación [s] del perfil en la prueba E5, mayor que en E3 porque el controlador de E5 frena más despacio | `0.6` |
| `comparar_estimador` | `true`: al final de P5 compara el EKF original con el mejorado (tarda unos minutos). `false`: no la ejecuta | `true` |

### 2. Ejecutar
Abrir `codigo/principal.mlx` y pulsar **Run All**. Se ejecutan las cinco pruebas seguidas (E1 a E5).

> **Importante:** guardar el `.mlx` solo cuando la ejecución haya terminado. Si se guarda antes, las figuras que quedan guardadas son las de la ejecución anterior.

### 3. Qué cambia en cada prueba con `usar_perfil = true`
No hay que tocar nada más: el principal activa automáticamente lo necesario en cada prueba.

| Prueba | Qué hace el perfil |
|---|---|
| E1 – Aceleración | Calcula el perfil de la recta y, a partir de él, la velocidad de crucero y el punto de frenada |
| E2 – Skidpad | Fija la velocidad del perfil y sustituye el volante fijo por Pure Pursuit (`ctrl.lateral = 'purepursuit'`); a la velocidad del perfil, con el volante fijo el coche subviraría y se saldría del carril |
| E3 – Autocross | Crea `p.perfil`, que `simularE3` usa como velocidad de referencia en cada punto |
| E4 – ACC | Sin cambios |
| E5 – Frenada de emergencia | Igual que E3, pero el perfil se consulta con la posición **estimada** por el EKF mejorado (`estimadorEstado.m`) y con la anticipación `t_ant_E5` |

Con `usar_perfil = false` ninguno de estos cambios se activa y el coche se comporta exactamente como el modelo base.

### 4. Resultados
Al ejecutar el principal, los resultados de cada simulación se guardan en `codigo/resultados/resultados_perfil.mat`, dentro de `resultados.practicas.(nombre_sim)`, junto con la configuración usada. Este archivo no se incluye en el repositorio, ya que sus resultados están recogidos en las tablas de este README: se crea automáticamente la primera vez que se ejecuta el principal, y en las siguientes ejecuciones se añade cada nueva simulación sin borrar las anteriores.

Para ver una animación de una simulación, primero hay que ejecutar el principal con esa configuración y después, desde la Command Window:

    animarSim('sim12_ekf', 'E3')

### 5. Circuito de la competición
El perfil necesita la geometría del circuito, que se calcula con `[s, kappa, P] = geometriaPista(centro, cerrado)`. Esta función es genérica: no contiene datos de ninguna pista, solo recibe los puntos del circuito y calcula la distancia recorrida `s` y la curvatura `kappa` en cada punto. Para usar otro circuito basta con que `centro` contenga sus puntos:

- **Si se da la línea central**: matriz `[x y]` de N×2, en metros y ordenada en el sentido de la marcha. Se usa directamente como `centro`.
- **Si se dan los conos**: dos matrices `[x y]`, una con los conos de la izquierda y otra con los de la derecha, emparejados uno a uno. La línea central es `centro = (cono_izq + cono_der) / 2`.

Si el circuito es una vuelta cerrada, se llama con `cerrado = true`. Si los puntos tienen ruido o están muy separados, conviene suavizar la línea central antes, porque la curvatura se calcula con tres puntos consecutivos y es sensible a ese ruido.

### 6. Configuración para la competición
La configuración elegida es la que viene por defecto en `principal.mlx` (la de la sim12, que con el estimador mejorado se guarda como `sim12_ekf`):

    datos_neumatico = 'neumatico_real';
    usar_perfil     = true;
    modelos         = struct('sensibilidad', true);
    t_ant_E5        = 0.6;

La justificación de esta elección está en el apartado "Conclusiones".

## Resultados frente al modelo base

Se han realizado 22 simulaciones, cada una con una ejecución completa de `principal.mlx` (las cinco pruebas). En todas se ha usado la misma planta (`pasoDinamico`) y los mismos ajustes del perfil (`t_ant = 0.3`, `margen_E1 = 2`, `k_seg = 1`, `alpha_max = 6°`); solo cambian el neumático y los modelos de adherencia activos. Cualquiera de ellos se puede reproducir ejecutando el principal con la configuración indicada en las tablas (ver "Cómo ejecutarlo").

### Resumen: modelo base frente a la configuración elegida

| Prueba | Modelo base (sim00) | Configuración elegida (sim12) | Mejora |
|---|---|---|---|
| E1 – Aceleración: tiempo hasta 75 m | 4,25 s | 3,93 s | −7,5 % |
| E1 – Distancia de parada (límite: 100 m) | 98,4 m | 97,4 m | Dentro del límite, con más margen |
| E2 – Skidpad: 2ª vuelta | 11,76 s | 4,74 s | −60 % |
| E3 – Autocross: vuelta | 26,32 s | 11,10 s | −58 % |
| E4 – ACC: separación mínima | 19,3 m | 19,3 m | Igual (el perfil no actúa) |
| E5 – Frenada de emergencia: distancia al obstáculo | 12,4 m | 20,0 m | Para con más margen |

La sim12 combina dos cambios respecto al modelo base: el perfil de velocidad y el neumático real. Para separar el efecto de cada uno, las tablas siguientes muestran todas las simulaciones con cada neumático.

### Simulaciones con el neumático base (sim00-sim08)

| Sim. | Perfil y modelos | E1 75 m [s] | E1 parada [m] | E2 2ª vuelta [s] | E3 vuelta [s] | E3 error lateral medio / máx. [m] | E5 dist. obstáculo [m] |
|---|---|---|---|---|---|---|---|
| sim00 | Sin perfil (modelo base) | 4,25 | 98,4 | 11,76 | 26,32 | 0,10 / 0,62 | 12,4 |
| sim01 | Perfil sin modelos | 3,94 | 98,5 | 5,09 | 11,49 | 0,27 / 0,71 | 19,5 |
| sim02 | Elipse | 3,94 | 98,5 | 5,09 | 11,89 | 0,19 / 0,72 | 19,5 |
| sim03 | Sensibilidad | 3,955 | 96,9 | 5,12 | 11,68 | 0,21 / 0,73 | 19,5 |
| sim04 | Cepillo | 3,94 | 98,5 | 5,06 | 11,52 | 0,25 / 0,72 | 19,5 |
| sim05 | Elipse + sensibilidad | 3,955 | 96,9 | 5,13 | 12,12 | 0,18 / 0,72 | 19,5 |
| sim06 | Elipse + cepillo | 3,94 | 98,5 | 5,06 | 11,90 | 0,19 / 0,72 | 19,5 |
| sim07 | Sensibilidad + cepillo | 3,955 | 96,9 | 5,16 | 11,72 | 0,20 / 0,73 | 19,5 |
| sim08 | Elipse + sensibilidad + cepillo | 3,955 | 96,9 | 5,16 | 12,13 | 0,18 / 0,72 | 19,5 |

### Simulaciones con el neumático real (sim09-sim21)

| Sim. | Perfil y modelos | E1 75 m [s] | E1 parada [m] | E2 2ª vuelta [s] | E3 vuelta [s] | E3 error lateral medio / máx. [m] | E5 dist. obstáculo [m] |
|---|---|---|---|---|---|---|---|
| sim09 | Sin perfil | 4,25 | 96,3 | 11,57 | 26,32 | 0,10 / 0,63 | 12,7 |
| sim10 | Perfil sin modelos | 3,92 | 98,6 | 4,71 | 10,94 | 0,19 / 0,77 | 20,0 |
| sim11 | Elipse | 3,92 | 98,6 | 4,71 | 11,28 | 0,15 / 0,77 | 20,0 |
| **sim12** | **Sensibilidad** | **3,93** | **97,4** | **4,74** | **11,10** | **0,15 / 0,79** | **20,0** |
| sim13 | Cepillo | 3,92 | 98,6 | 4,75 | 11,09 | 0,15 / 0,79 | 20,0 |
| sim14 | Pacejka | 3,92 | 98,6 | 4,83 | 11,20 | 0,15 / 0,79 | 20,0 |
| sim15 | Elipse + sensibilidad | 3,93 | 97,4 | 4,75 | 11,47 | 0,14 / 0,76 | 20,0 |
| sim16 | Elipse + cepillo | 3,92 | 98,6 | 4,75 | 11,34 | 0,14 / 0,77 | 20,0 |
| sim17 | Elipse + Pacejka | 3,92 | 98,6 | 4,83 | 11,40 | 0,14 / 0,77 | 20,0 |
| sim18 | Sensibilidad + cepillo | 3,93 | 97,4 | 4,87 | 11,27 | 0,14 / 0,79 | 20,0 |
| sim19 | Sensibilidad + Pacejka | 3,93 | 97,4 | 4,95 | 11,38 | 0,14 / 0,79 | 20,0 |
| sim20 | Elipse + sensibilidad + cepillo | 3,93 | 97,4 | 4,87 | 11,53 | 0,13 / 0,77 | 20,0 |
| sim21 | Elipse + sensibilidad + Pacejka | 3,93 | 97,4 | 4,95 | 11,60 | 0,13 / 0,77 | 20,0 |

En E4 (ACC) la separación mínima es de 19,3 m en todas las simulaciones, porque el perfil no actúa en esa prueba.

### Lo que muestran las tablas

- **El perfil es la mejora principal.** Con el mismo neumático (sim00 frente a sim01), el perfil reduce la aceleración un 7 %, el skidpad un 57 % y el autocross un 56 %.
- **El neumático real solo mejora con el perfil.** Sin perfil, el autocross no cambia (26,32 s en sim00 y en sim09). Con el perfil, baja de 11,49 s (sim01) a 10,94 s (sim10).
- **Los modelos de adherencia hacen el perfil más conservador.** Con el neumático real, el autocross va de 10,94 s sin modelos a 11,60 s con tres modelos. A cambio, el error lateral medio baja de 0,19 m a 0,13 m.
- **La sensibilidad es el único modelo que cambia la frenada en recta.** El coche para antes (97,4 m en lugar de 98,6 m), con más margen hasta el límite de 100 m.
- **Ninguna de las 22 simulaciones se sale de la pista ni choca.**

## Mejora del estimador (consecuencia del perfil)

### El problema
Gracias al perfil de velocidad el coche va mucho más rápido y la velocidad de este varía, a esta velocidad el estimador de estado de la P5 deja de ser fiable. Este estimador de estado (EKF) lo que hace es estimar la posición, el rumbo y la velocidad [X, Y, ψ, vx], predice con la IMU (giróscopo y acelerómetro) y corrige con el GPS (20 Hz, σ = 0,5 m). Tenía tres limitaciones:
- **Suponía que el coche no derrapa (vy = 0).** A 8 m/s (velocidad a la que iba el coche en el modelo base), es una buena aproximación, pero con la implementación del perfil y el aumento de esta velocidad (hasta unos 30 m/s y 15 m/s² de aceleración lateral) el coche derrapa en las curvas y la posición predicha se desvía.
- **Su matriz Q era muy grande.** El filtro se estaba fiando tan solo del GPS, por lo que, el error de posición quedaba al nivel del ruido del GPS (~0,33 m) y el control lateral seguía ese ruido.
- **No tenía en cuenta el sesgo del giróscopo**, el simulador permite que se active.

Para comprobar si el EKF original aguanta la velocidad del perfil, se ha simulado una vuelta completa al circuito del autocross con el mismo esquema de la E5 (sensores con ruido y estimador), pero sin obstáculo. Con el EKF original, el coche se salía de la pista en 8 de 15 vueltas (3 escenarios con 5 repeticiones cada uno). En la E5 real esto no llega a ocurrir, porque el coche se detiene ante el obstáculo antes de la primera curva.

### Los tres cambios
Se ha modificado `estimadorEstado.m`, manteniendo su interfaz, con tres cambios que solo funcionan juntos (añadir solo uno no mejora o incluso empeora la estimación):

1. **Velocidad lateral en la predicción.** vy se obtiene del modelo de bicicleta en régimen estacionario, con la rigidez de deriva trasera del neumático real:

$$v_y = r\left(l_t - \frac{m\,l_d\,v_x^2}{C_{\alpha t}\,L}\right)$$

donde r es la velocidad de guiñada medida por el giróscopo, corregida con el sesgo estimado.

2. **Matriz Q calculada a partir de los sensores** en vez de valores fijos. El rumbo que debe seguir el coche se integra con el ruido del giróscopo, la velocidad se integra con el ruido del acelerómetro y la posición se integra con el error del modelo de vy.
3. **Sesgo del giróscopo como quinto estado** del filtro: [X, Y, ψ, vx, b], con r = giro medido − b.

Al realizar el ajuste se ha llegado a la conclusión de que cuando hay mucha incertidumbre inicial en el sesgo (`P0_sesgo = 0,05²`), ese estado absorbe los errores del modelo en las primeras curvas, lo que hace que se estime un sesgo falso. Al perder el GPS, el rumbo se integra con ese sesgo y el coche se salía. Para solucionarlo se ha integrado `P0_sesgo = 0,01²`, esto corresponde a un giróscopo calibrado, lo que resuelve el problema que se tenía.

### Resultados del Estimador
Para medir la mejora se ha simulado una vuelta completa al circuito del autocross, con el esquema de la E5 pero sin obstáculo, con el perfil de la sim12, comparando el EKF original y el mejorado en tres escenarios y con 5 semillas de ruido cada uno (`comparaEstimador.m`):

| Escenario | Estimador | Error EKF medio [m] | Error EKF máx. [m] | Error lateral medio [m] | Error lateral máx. [m] | Vuelta [s] | Salidas de pista |
|---|---|---|---|---|---|---|---|
| Normal | EKF P5 | 0,334 | 0,96 | 0,384 | 1,79 | 11,81 | 3/5 |
| Normal | Mejorado | 0,188 | 0,83 | 0,262 | 1,20 | 11,73 | 0/5 |
| Sesgo del giróscopo (0,02 rad/s) | EKF P5 | 0,335 | 0,97 | 0,399 | 1,73 | 11,83 | 3/5 |
| Sesgo del giróscopo (0,02 rad/s) | Mejorado | 0,194 | 0,83 | 0,287 | 1,13 | 11,75 | 0/5 |
| Corte de GPS de 1 s | EKF P5 | 0,387 | 1,68 | 0,535 | 3,47 | 14,06 | 2/5 |
| Corte de GPS de 1 s | Mejorado | 0,205 | 0,84 | 0,271 | 1,01 | 11,72 | 0/5 |

Se ha considerado como salida de la pista, el momento en el que se obtiene un error lateral mayor a 1,5 m, ya que como dicen las normas de la competición la pista tiene 3 m de carril.

![Comparación del estimador](resultado_graficas2/sim12_ekf/sim12_ekf_E5_comparacion-estimador.png)

El estimador mejorado reduce el error de posición entre un 42 % y un 47 % y el error lateral medio entre un 28 % y un 49 %, y pasa de 8 salidas de pista en 15 vueltas a ninguna, también con sesgo del giróscopo y con pérdida de GPS. El tiempo de vuelta es prácticamente el mismo: **la mejora es de fiabilidad, no de velocidad.**

En la prueba del frenado de emergencia, tal y como está definida, con el obstáculo a 29 m, el coche consigue pararse a los 1,6 s, esta mejora apenas se nota, ya que se detiene a 19,3 m del obstáculo y con el EKF original el coche se detenía a 20 m del obstáculo, sin llegar a chocar. Las pruebas E1 a E4 no usan el estimador y dan exactamente los mismos resultados que la sim12, por lo que las tablas anteriores siguen siendo válidas.

### Anticipación en E5 (`t_ant_E5`)
En la prueba en la que entra el estimador, la prueba del frenado de emergencia, se usa el control longitudinal del ACC, esto hace que el coche frene más despacio de lo que lo hace el PI del autocross. Con la anticipación de E3 (0,3 s) el coche se saldría de la pista, esto también pasaría con el estado real. Es por esto que se usa un tiempo de anticipación de 0,6 s, `t_ant_E5 = 0,6 s`, gracias a este tiempo de anticipación se consigue completar la vuelta.

## Conclusiones
### Ventaja frente al modelo base
Como se puede suponer, la principal mejora frente al modelo del que se partía es el perfil de velocidad. En el modelo base las velocidades se fijaban a mano, el perfil reduce el tiempo de la aceleración un 7 %, el del skidpad un 57 % y el del autocross un 56 % (de 26,3 s a 11,5 s con el neumático base). También es importante decir que en las simulaciones que se han realizado, gracias a cómo se ha configurado el perfil de velocidad y los diferentes modelos de adherencia el coche no se ha salido de la pista ni ha chocado.

Los resultados también muestran que con un neumático mejor, por sí solo (sin la implementación del perfil de velocidad) los tiempos apenas mejoran. Sin el perfil, el neumático real deja el autocross exactamente igual (26,3 s) ya que el coche sigue circulando a una velocidad fija. Mientras que con el perfil ese agarre extra se convierte en tiempo, el autocross baja de 11,49 s a 10,94 s (−4,8 %). La mejora es menor que el aumento de agarre (+16 %), porque en las rectas el límite lo pone el motor y no el neumático.

### Efecto de los modelos de adherencia
Los modelos de adherencia consiguen que el perfil que se ha implementado sea más conservador (sea más cuidadoso). En la prueba del autocross, al implementar todos los modelos de adherencia, el tiempo de vuelta aumenta 0,65 s como máximo, es decir, aumenta un 6 % con los tres modelos activos. A cambio de aumentar este tiempo, el coche sigue una mejor trazada, teniendo un error lateral menor, pasando de 0,19 m a 0,13 m, esto corresponde a un decremento de error lateral del 31 %. Gracias al modelo de sensibilidad a la carga, en la prueba de aceleración el coche gana margen de frenada debido a que al frenar el vehículo se inclina hacia delante por lo que, perderá adherencia en el eje delantero, entonces este modelo lo que hará será advertir de esto para que el vehículo comience a frenar un poco antes.

Se ha podido comprobar en las simulaciones que los modelos de adherencia no se combinan siempre igual, también se ha comprobado que cuantos más modelos de adherencia se le metan al perfil no significa que vayan a mejorar más el coche.
Para entender cómo se combinan los modelos hay que fijarse en qué prueba actúa cada uno de ellos como se explicó en el apartado de los modelos de adherencia. La elipse actúa cuando se frena o acelera a la vez que se gira, es decir, actúa en las curvas, la sensibilidad a la carga y los modelos de deriva actúan en las curvas, y en el caso de la sensibilidad es capaz de actuar en la frenada en recta. Es por esto, que en una recta (aceleración) solo actúa la sensibilidad, y en el skidpad (una curva a velocidad constante, sin frenar ni acelerar) no actúa la elipse. El autocross combina de todo, tanto curvas como rectas, aceleraciones, frenadas etc, por lo que, en esta prueba actúan todos los modelos a la vez.

En el autocross, la combinación de los modelos afecta al tiempo que tarda en función del límite de agarre que recorta cada modelo. Sensibilidad reduce el límite lateral y el de frenada, los modelos de deriva (Brush y Pacejka) reducen el límite lateral que se usa en las curvas y la elipse no reduce ningún límite, este modelo hace que se reparta el agarre entre frenar o acelerar y girar. Teniendo el neumático real se han podido sacar las siguientes conclusiones: 
- **Elipse + sensibilidad: se suman.** Estos modelos actúan sobre cosas distintas como ya se ha explicado, por lo que el tiempo que se añade de cada modelo se suma. Teniendo en cuenta el autocross, la elipse sola añade 0,34 s a la vuelta y el modelo de sensibilidad solo añade 0,16 s, si observamos la tabla de los resultados obtenidos en las simulaciones, en esta prueba cuando se combinan las dos se obtiene 0,53 s que es prácticamente la suma de la actuación de los dos modelos por separado.
- **Sensibilidad + deriva: se multiplican.** Ambos modelos actúan sobre el límite lateral, ambos recortan el mismo límite, por lo que el segundo modelo que actúe va a realizar un recorte del límite lateral sobre el que ya estaba recortado por el modelo anterior. Con el modelo de deriva de Brush se obtiene: 15,43 m/s² × 0,946 = 14,60 m/s², exactamente el valor obtenido. Como los recortes son pequeños, en tiempo de vuelta el resultado es prácticamente la suma de los dos efectos.
- **Elipse + deriva: se suman solo en parte.** Con el modelo de deriva, el vehículo toma las curvas algo más despacio de lo que permitiría el agarre máximo, mientras que, la elipse se calcula con ese valor máximo. Es por este motivo por el cual en una curva le sobra algo de agarre, este agarre lo puede usar para frenar o acelerar en las entradas y salidas y recuperar parte del tiempo perdido. Sobre la elipse, el cepillo solo añade el 40 % de su efecto y Pacejka el 50 %.

Estas reglas han permitido predecir, antes de simularlas, el resultado de las combinaciones de tres modelos: 11,53 s previstos para elipse + sensibilidad + cepillo (11,53 s simulados) y 11,59 s para elipse + sensibilidad + Pacejka (11,60 s simulados).

### Configuración elegida para la competición
La combinación final elegida tras realizar las distintas pruebas y simulaciones, es la simulación 12 (sim12). Las características de esta son: neumático real y perfil de velocidad con el modelo de sensibilidad a la carga. Se ha elegido esta ya que es la que obtiene el mejor equilibrio entre velocidad y precaución, con el objetivo de realizar la carrera lo más rápido posible y sin ninguna penalización.

La opción más rápida que se ha obtenido de las diferentes simulaciones es la del perfil de velocidad sin ningún modelo, el modelo de sensibilidad finalmente elegido para la competición es tan solo 0,16 s más lento en el autocross, es decir tarda un 1,5 % más.

Como ya se ha mencionado, el modelo de sensibilidad es el único que da un pequeño margen de frenada en la prueba de la aceleración, llegando a pararse a los 97,4 m en vez de a los 98,6 m teniendo el límite de los 100 m. Además el modelo también realiza una mejora de la trazada ya que el error lateral medio disminuye de 0,19 m a 0,15 m y, por último, el parámetro principal de este modelo, kμ, se obtiene de los datos medidos del neumático, no de un valor supuesto.

Como ya se ha mencionado, y si se observan los resultados de las simulaciones, realizar el perfil con más modelos no compensa, ya que en la sim21 por ejemplo, teniendo los 3 modelos, el error lateral medio tan solo disminuye 2 cm mientras que tarda medio segundo más que teniendo solo el modelo de la sensibilidad.

### Limitaciones y trabajo futuro
- **La planta.** El simulador (`pasoDinamico`) usa cargas estáticas y un neumático lineal saturado, así que no penaliza a un perfil demasiado optimista. Por eso, con esta planta los modelos no pueden demostrar una ventaja de tiempo. Para cuantificarla haría falta una planta con transferencia de carga, adherencia combinada y el neumático de Pacejka.
- **Valores supuestos.** El reparto de la transferencia lateral entre ejes (`lltd = 0,5`) y la sensibilidad del neumático base (kμ = 0,12) no proceden de datos medidos.
- **Carga aerodinámica.** No se ha considerado. Con alerones, el agarre aumentaría con la velocidad, y el perfil debería tenerlo en cuenta.
- **Circuito desconocido.** En la competición, el simulador proporciona los conos que ve el coche en cada momento, pero el perfil actual se calcula con la pista completa. Habría que recalcularlo sobre el tramo visible en cada momento, con velocidad final cero al final del tramo, hasta completar el mapa en la primera vuelta; `perfilVelocidad.m` ya admite tramos abiertos (`cerrado = false`, `v_ini`, `v_fin`). No se ha implementado por falta de tiempo y queda como trabajo futuro.
- **Estimador.** Con el perfil, el EKF original dejaba de ser fiable a alta velocidad. Se ha mejorado y ahora no saca al coche de la pista en ningún escenario probado (ver "Mejora del estimador"). Su limitación es que la velocidad lateral se calcula con un modelo lineal en régimen estacionario, que deja de ser exacto cerca de la saturación del neumático.

## Autor
Alberto Casares Hervías — Grado en Ingeniería Robótica, Electrónica y Mecatrónica, Universidad de Málaga.

**Uso de herramientas de IA.** Durante el proyecto se ha utilizado Claude (Anthropic) como asistente para: apoyo en la programación y depuración de las funciones en MATLAB, análisis de los resultados de las simulaciones, redacción y revisión de este README. Las decisiones de diseño, la ejecución de las simulaciones y la revisión final de código y textos son del autor.

## Referencias
1. Formula Student Germany. *Formula Student Rules 2026*, v1.0. https://www.formulastudent.de/fileadmin/user_upload/all/2026/rules/FS-Rules_2026_v1.0.pdf
2. Kabzan, J. et al. (2020). AMZ Driverless: The full autonomous racing system. *Journal of Field Robotics*, 37(7), 1267–1294.
3. Paden, B., Čáp, M., Yong, S. Z., Yershov, D. y Frazzoli, E. (2016). A Survey of Motion Planning and Control Techniques for Self-Driving Urban Vehicles. *IEEE Transactions on Intelligent Vehicles*, 1(1), 33–55. https://doi.org/10.1109/TIV.2016.2578706
4. Kapania, N. R., Subosits, J. y Gerdes, J. C. (2019). A Sequential Two-Step Algorithm for Fast Generation of Vehicle Racing Trajectories. arXiv:1902.00606. https://arxiv.org/abs/1902.00606
5. Milliken, W. F. y Milliken, D. L. (1995). *Race Car Vehicle Dynamics*. SAE International.
6. Pacejka, H. B. (2012). *Tire and Vehicle Dynamics* (3.ª ed.). Butterworth-Heinemann.
7. Harsh, D. y Shyrokau, B. (2019). Tire Model with Temperature Effects for Formula SAE Vehicle. *Applied Sciences*, 9(24), 5328. https://doi.org/10.3390/app9245328
8. Harsh, D. (2018). *Full Vehicle Model of a Formula Student Car* (tesis de máster). Delft University of Technology.
9. Coulter, R. C. (1992). *Implementation of the Pure Pursuit Path Tracking Algorithm* (CMU-RI-TR-92-01). Carnegie Mellon University.
10. Heilmeier, A., Wischnewski, A., Hermansdorfer, L., Betz, J., Lienkamp, M. y Lohmann, B. (2020). Minimum curvature trajectory planning and control for an autonomous race car. *Vehicle System Dynamics*, 58(10), 1497–1527. https://doi.org/10.1080/00423114.2019.1631455
11. Kalman, R. E. (1960). A New Approach to Linear Filtering and Prediction Problems. *Journal of Basic Engineering*, 82(1), 35–45. https://doi.org/10.1115/1.3662552
12. Thrun, S., Burgard, W. y Fox, D. (2005). *Probabilistic Robotics*. MIT Press.
