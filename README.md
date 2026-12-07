# Perfil de velocidad limitado por adherencia — Formula Student Driverless

## Resumen
Se trata de un proyecto en el que se va a simular un vehículo eléctrico autónomo basado en los vehículos usados en la competición Formula Student Driverless, el vehículo esta construido sobre el modelo de bicicleta en MATLAB. El aspecto en el que se ha elegido profundizar es el **perfil de velocidad limitado por adherencia**: en lugar de circular a una velocidad constante en las diferentes pruebas a las que se va ha enfrentar el vehículo, el coche calcula en cada punto del circuito la velocidad máxima que permite el agarre del neumático, consiguiendo así, que el coche realice las pruebas en el menor tiempo posible. 

Para lograr estimar este límite de adherencia se han implementado cuatro **modelos de adherencia** (elipse de adherencia combinada, sensibilidad a la carga, deriva con saturación y neumático Pacejka), comparados en 22 simulaciones con dos neumático distintos. 

En comparación con el modelo base del cual se ha partido, el perfil reduce el tiempo de vuelta del autocross un 56% y el del skidpad un 57% sin salidas de pista. Los modelos de adherencia hacen el perfil de velocidad algo mas conservador, mejorando el seguimiento de la trayectoria y el margen de frenada (además de su principal virtud que es la de mejorar el tiempo que tarda en completar cada una de las pruebas). Al final del documento se justifica la configuración elegida para la competición.

## Contexto del proyecto

## Motivación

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
