# Perfil de velocidad limitado por adherencia — Formula Student Driverless

## Resumen
Se trata de un proyecto en el que se simula un vehículo eléctrico autónomo basado en los vehículos de la competición Formula Student Driverless. El vehículo está modelado mediante el modelo de bicicleta en MATLAB. El aspecto en el que se ha elegido profundizar es el **perfil de velocidad limitado por adherencia**: en lugar de circular a una velocidad constante en las diferentes pruebas a las que se enfrenta el vehículo, el coche calcula en cada punto del circuito la velocidad máxima que permite el agarre del neumático, consiguiendo así que realice las pruebas en menos tiempo.

Para estimar este límite de adherencia se han implementado cuatro **modelos de adherencia** (elipse de adherencia combinada, sensibilidad a la carga, deriva con saturación y neumático Pacejka), comparados en 22 simulaciones con dos neumáticos distintos.

En comparación con el modelo base del que se ha partido, el perfil reduce el tiempo de vuelta del autocross un 56 % y el del skidpad un 57 %, sin salidas de pista. Los modelos de adherencia hacen el perfil de velocidad algo más conservador, a cambio de mejorar el seguimiento de la trayectoria y el margen de frenada. Al final del documento se justifica la configuración elegida para la competición.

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

**Modelo base.** El seguimiento de trayectoria del modelo base usa el algoritmo Pure Pursuit [9].

## Modelos de adherencia implementados
El perfil de velocidad se calcula en la función de MATLAB `perfilVelocidad.m`, que recibe todos los modelos que se quieren activar (`modelos.elipse`, `modelos.sensibilidad`, `modelos.deriva`). Cada uno de estos modelos tiene su propia función y se puede usar en el perfil de velocidad tanto por separado como combinado con los demás. Por el contrario, si no se activa ninguno de los modelos, el perfil usa el mismo límite de agarre que la planta del modelo base: el agarre de cada eje con cargas estáticas, con el límite lateral fijado por el eje de menor rozamiento y el longitudinal por la suma de los dos ejes.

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
El coeficiente de adherencia de un neumático es sensible a la carga vertical a la que este está soportando, al aumentar esta carga el coeficiente disminuye ligeramente [6]. Cuando la carga es estática esto no ocurre, por lo que, el modelo no tiene efecto, mientras que al girar, frenar o acelerar la carga se transfiere entre ruedas. Lo que hace que la rueda con mas carga gane menos agarre del que pierde la menos cargada, y el conjunto agarra menos.

La ley física usada para el desarrollo de este modelo se basa en la ecuación que define la adherencia en función de la carga vertical, esta ecuación viene definida como:
μ(Fz) = μ0 · (1 − kμ · (Fz − Fz0) / Fz0)
Donde Fz0 = m·g/4, define la carga de cada rueda en reposo. ΔFz = m·ay·h_cg/vía, es la transferencia de carga lateral, por último, queda por definir la transferencia de carga longitudinal,  ΔFz = m·ax·h_cg / L.

El escript sensibilidad.m realiza el cálculo de la transferencia de carga lateral (en cada eje) y longitudinal (entre los ejes) y, con la ley de muCarga.m, se obtiene el límite resultante. Los datos del vehículo son la altura del centro de gravedad (0,3 m) y la vía (1,2 m) del coche de TU Delft (Datos del vehículo de donde se han sacado los datos del neumático real) [8]. El reparto de la transferencia lateral entre ejes (lltd = 0,5) es un valor supuesto. La sensibilidad kμ vale 0,084 con el neumático real, obtenida de su coeficiente de Pacejka pDy2 [7]. El neumático base no trae ese dato, así que se ha supuesto kμ = 0,12.

Este modelo es el único que realiza cambios en la frenada durante una recta, teniendo el cuenta el neumático real reduce el límite lateral un 5,2% y el de frenada un 3,3%.

Para poder usar el modelo es necesario activar modelos = struct('sensibilidad', true). Para que el modelo funcione de forma correcta necesita los siguientes parámetros: p.h_cg, p.via, p.lltd y p.k_mu, estos parámetros son definidos en los dos bloques que se han realizado del neumático, es decir, se pueden encontrar tanto en el bloque que contiene el modelo del neumático base y en el modelo del neumático real. kμ es calculado autmáticamente según el criterio elegido en datos_neumatico.

### 3. Deriva con saturación (modelo de cepillo)
En un neumático, la fuerza lateral no salta de golpe al máximo de su capacidad, esta crece conforme al ángulo de deriva y se va saturando de forma suave. Este modelo de cepillo (Brush) [6] describe la curva con la misma pendiente inicial (rigidez de deriva Cα) y el mismo máximo (μ·Fz) que el neumático lineal saturado del modelo base: Fy = Cα·α − Cα²/(3·Fmax)·α² + Cα³/(27·Fmax²)·α³, válida hasta el ángulo de saturación αsl = 3·Fmax / Cα. 

La función de matlab definida como neumaticoDerivabrush(alpha, Fz, mu, C) calcula la curva de cada eje. Cuando se aplica este modelo al perfil, el ángulo de deriva permitido en curva se limita a 6° y el límite lateral se reduce en la fracción del pico que da el neumático a ese ángulo, f = Fy(6°) / Fmax. Manda el eje con menor fracción.

Cuando se realiza este modelo con el neumático real, f = 0,946, es decir, el límite lateral baja un 5,4 %. Mientras que, con el neumático del modelo dado de base, el efecto es menor (f = 0,986), esto se debe a que cuando eje trasero llega a los 6° este ya se ha saturado.

Para poder usar este modelo de adherencia es de suma importancia que: modelos = struct('deriva', 'brush');. El ángulo de deriva máximo se cambia en opc_perfil.alpha_max, que por defecto vale 6° (6*pi/180). Esta función es valida para los dos modelos del neumático, ya que simplemente coge los datos que necesita.

### 4. Neumático Pacejka
La formula mágica de Pacejka [6] describe el modelo empírico del neumático más usado. Determina la curva medida de fuerza lateral frente a deriva, incluido el pico y la ligera caida posterior:  Fy = D · sin(C · arctan(B·α − E·(B·α − arctan(B·α)))), donde D = μ·Fz es el pico, C la forma de la curva, E la curvatura cerca del pico y B se ajusta para que la rigidez inicial sea Cα.

La función descrita en un script de matlab, definida como modeloDerivaPacejka(alpha, Fz, tir), lo que hace es evaluar la curva con los coeficientes del neumático real [7]. Mientras que, en el perfil se realiza lo mismo que en el modelo de deriva de Brush, usando el mismo límite de 6°.

Cuando en ángulo de deriva tiene el valor del límite (6°), lo que hace Pacejka es dar el 91,4% del pico de fuerza (f = 0,914), este modelo es el modelo de deriva mas conservador, ya que el modelo de deriva de cepillo, con la misma rígidez y el mismo pico, llega antes a su máximo y por eso es mas optimista.

Para lograr acticar el modelo de neumático de Pacejka hay que realizar las siguientes intervenciones en el código: modelos = struct('deriva', 'pacejka'), también hay que tener en cuenta que en el proyecto se ha introducido un neumático real, como se ha comentado anteriormente, para poder realizar este modelo del neumático, es por esto que este modelo solo se puede realizar con los parámetros del modelo del nuemático real, ya que con el modelo del neumático base no se tienen los suficientes datos del neumático como para realizarlo. Dicho esto tambien se quiere hacer enfasis en que se ha preferido tomar un modelo real de un neumático ya usado en la competición que pasar a poner datos aleatorios o inventados. Es por esto que en principal.mlx datos_neumatico = 'neumatico_real' para poder obtener los coeficientes del neumático p.tir. Es alternativo al modelo de cepillo: modelos.deriva admite 'brush' o 'pacejka', pero no los dos a la vez.

## Estructura del repositorio

## Cómo ejecutarlo

### Requisitos
- MATLAB con soporte para Live Scripts (`.mlx`).
- Todos los archivos `.m` del repositorio en la misma carpeta que `principal.mlx` (o añadidos al *path* de MATLAB).

### 1. Elegir la configuración
Toda la configuración está al principio de `principal.mlx`, en dos bloques:

**Interruptor de neumático**
- `datos_neumatico = 'base';`: neumático de las prácticas.
- `datos_neumatico = 'neumatico_real';`: neumático real de Formula Student [7].

**CONFIGURACIÓN DE LA SIMULACIÓN**

| Variable | Qué hace | Valor por defecto |
|---|---|---|
| `nombre_sim` | Nombre con el que se guardan los resultados | `'sim12'` |
| `usar_perfil` | `true`: usa el perfil de velocidad. `false`: modelo base (velocidades fijas de las prácticas) | `true` |
| `modelos` | Modelos de adherencia activos (ver apartado "Modelos de adherencia implementados") | `struct('sensibilidad', true)` |
| `opc_perfil` | `k_seg`: factor de seguridad sobre el agarre (1 = 100 %). `alpha_max`: ángulo de deriva máximo de los modelos de deriva | `struct('k_seg', 1, 'alpha_max', 6*pi/180)` |
| `t_ant` | Anticipación [s] con la que el coche mira el perfil por delante en el autocross. No conviene bajar de 0,3 s: con menos, el coche llega pasado a las curvas cerradas | `0.3` |
| `margen_E1` | Distancia [m] antes del límite de frenada en la que el perfil de la aceleración detiene el coche | `2` |

### 2. Ejecutar
Abrir `principal.mlx` y pulsar **Run All**. Se ejecutan las cinco pruebas seguidas (E1 a E5).

> **Importante:** guardar el `.mlx` solo cuando la ejecución haya terminado. Si se guarda antes, las figuras que quedan guardadas son las de la ejecución anterior.

### 3. Qué cambia en cada prueba con `usar_perfil = true`
No hay que tocar nada más: el principal activa automáticamente lo necesario en cada prueba.

| Prueba | Qué hace el perfil |
|---|---|
| E1 – Aceleración | Calcula el perfil de la recta y, a partir de él, la velocidad de crucero y el punto de frenada |
| E2 – Skidpad | Fija la velocidad del perfil y sustituye el volante fijo por Pure Pursuit (`ctrl.lateral = 'purepursuit'`); a la velocidad del perfil, con el volante fijo el coche subviraría y se saldría del carril |
| E3 – Autocross | Crea `p.perfil`, que `simularE3` usa como velocidad de referencia en cada punto |
| E4 – ACC | Sin cambios |
| E5 – Frenada de emergencia | Igual que E3, pero el perfil se consulta con la posición **estimada** por el EKF |

Con `usar_perfil = false` ninguno de estos cambios se activa y el coche se comporta exactamente como el modelo base.

### 4. Resultados
Los resultados de cada simulación se guardan en `resultados/resultados_perfil.mat`, dentro de `resultados.practicas.(nombre_sim)`, junto con la configuración usada. Si el archivo ya existe, se añade la nueva simulación sin borrar las anteriores.

Para ver una animación de una prueba ya guardada, desde la Command Window:

    animarSim('sim12', 'E3')

### 5. Circuito de la competición
El perfil necesita la geometría del circuito, que se calcula con `[s, kappa, P] = geometriaPista(centro, cerrado)`. Esta función es genérica: no contiene datos de ninguna pista, solo recibe los puntos del circuito y calcula la distancia recorrida `s` y la curvatura `kappa` en cada punto. Para usar otro circuito basta con que `centro` contenga sus puntos:

- **Si se da la línea central**: matriz `[x y]` de N×2, en metros y ordenada en el sentido de la marcha. Se usa directamente como `centro`.
- **Si se dan los conos**: dos matrices `[x y]`, una con los conos de la izquierda y otra con los de la derecha, emparejados uno a uno. La línea central es `centro = (cono_izq + cono_der) / 2`.

Si el circuito es una vuelta cerrada, se llama con `cerrado = true`. Si los puntos tienen ruido o están muy separados, conviene suavizar la línea central antes, porque la curvatura se calcula con tres puntos consecutivos y es sensible a ese ruido.

### 6. Configuración para la competición
La configuración elegida es la que viene por defecto en `principal.mlx` (sim12):

    datos_neumatico = 'neumatico_real';
    usar_perfil     = true;
    modelos         = struct('sensibilidad', true);

La justificación de esta elección está en el apartado "Conclusiones".

## Resultados frente al modelo base

## Conclusiones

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
