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

## Modelos de adherencia implementados

### 1. Elipse de adherencia combinada

### 2. Sensibilidad a la carga del neumático

### 3. Deriva con saturación (modelo de cepillo)

### 4. Neumático Pacejka

## Estructura del repositorio

## Cómo ejecutarlo

## Resultados frente al modelo base

## Conclusiones

## Autor
Alberto Casares Hervías— Grado en Ingeniería Robótica, Electrónica y Mecatrónica, Universidad de Málaga.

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
