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
| Skidpad | E2 | 2,5 vueltas a una trayectoria circular (radio interior 15,25 m, carril de 3 m); solo se cronometra la 2ª vuelta |
| Autocross | E3 | Una vuelta a un circuito delimitado por conos |
| ADAS | E4 y E5 | Seguimiento de un vehículo líder con ACC (E4) y autocross con estimador de estado (EKF con GPS + IMU) y frenado de emergencia por TTC ante un obstáculo (E5) |

El **modelo base** es el simulador construido durante las prácticas P1-P5: un modelo dinámico de bicicleta (`pasoDinamico`) con estado [X, Y, ψ, vx, vy, r] y entradas [Fx, δ], con neumático lineal saturado por eje y cargas normales estáticas (sin transferencia de carga). Incluye un control de velocidad PI, un ACC para el seguimiento del líder, seguimiento de trayectoria con Pure Pursuit en el autocross (en el skidpad el volante va fijo), un estimador de estado EKF que fusiona GPS e IMU y un frenado de emergencia por TTC. En este modelo base las velocidades de referencia se fijan a mano (velocidad de crucero y punto de frenada en la aceleración, velocidad constante en el resto de pruebas), sin tener en cuenta el agarre disponible; ese es el punto de partida que mejora este proyecto.

## Motivación
En el modelo base se partía de una velocidad de referencia fija para cada una de las pruebas, esta velocidad era introducida a mano. Debido a esto se tenía el problema de que por ejemplo el coche desaprovechara las velocidades que podía alcanzar en una recta, o si se observa desde otra perspectiva, si se introducía una velocidad muy elevada el coche no realiza las curvas de forma correcta ya que se podría producir tanto el subviraje como el sobreviraje, lo que conllevaría a tener penalizaciones. 

Por ejemplo: en el autocross, el coche circula a 8 m/s durante toda la vuelta. Esto tiene dos problemas. Por un lado, se desaprovecha el agarre del neumático: en las rectas y en las curvas amplias el coche podría ir mucho más rápido sin perder adherencia, y la vuelta tarda 26,3 s.  Por otro, si se sube la velocidad fija para ganar tiempo, el coche llega demasiado rápido a las curvas cerradas y se sale de la pista. Además, ese valor hay que ajustarlo a mano para cada circuito, y en la competición final el circuito es desconocido de antemano.

Para solucionar este problema se ha realizado el **perfil de velocidad**. Consisten en calcular, para cada punto del circuito, la velocidad máxima a la que el coche puede pasar sin superar el límite de adherencia. Cuando se encuentra en una curva la velocidad viene dada por la adherencia lateral máxima que admite el neumático y por la curvatura k de la trayectoria ($$v_{max} = \sqrt{\frac{a_{y,max}}{|\kappa|}}$$).

A partir de ahí, se ha completado el perfil respetando la aceleración y frenada máximas, de esta forma el coche conseguirá frenar a tiempo antes de cada curva a la que se enfrente y acelerar al salir de estas. Así se consigue adaptar la velocidad automáticamente a cualquier circuito, sin ajustes manuales.

De todas formas, el perfil solo es tan bueno como la estimación del límite de adherencia en la que se base. Por lo que, suponer un coeficiente de adherencia μ fijo, tal y como estaba el modelo inicial, realiza una gran simplificación. Mientras que, en la realidad el agarre disponible del neumático se reparte entre frenar y girar, disminuye notablemente al aumentar la carga sobre el neumático y depende del ángulo de deriva. Debido a esto, no se ha limitado a implementar el perfil, sino que se estudia cómo cambia al estimar el límite de adherencia con modelos realistas del neumático.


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

## Referencias
