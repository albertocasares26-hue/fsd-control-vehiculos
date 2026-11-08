function p = parametros()
    p = struct();
    p.m = 230;
    % ... resto de parámetros de P3 ...
    p.m    = 230;      % masa [kg]                              
    p.g    = 9.81;     % gravedad [m/s^2]
    p.rho  = 1.225;    % densidad del aire [kg/m^3]
    p.Cd   = 1.0;      % coef. aerodinámico                       
    p.Af   = 1.1;      % área frontal [m^2]                        
    p.fr  = 0.022;    % coef. de resistencia a la rodadura       
    p.Fx_drive_max = 2500;   % fuerza motriz máxima [N]           
    p.Fx_brake_max = 5000;   % fuerza de frenado máxima [N]       
    p.theta        = 0;      % inclinación de la calzada [rad]

    % adherencia por eje
    p.mu_t = 1.5; 
    p.mu_d = 0.95*p.mu_t; 

    % dinámica lateral del vehículo
    p.ld = 0.765; % CG-eje delantero [m] 
    p.lt = 0.765; % CG-eje trasero [m]
    p.Iz = 130; % inercia en guiñada [kg·m^2]
    p.Cad = 35000; % rigidez de deriva delantera [N/rad]
    p.Cat = 50000; % rigidez de deriva trasera [N/rad]

    % Ley ACC
    p.d0 = 6; % distancia mín de parada [m]
    p.h = 1.5; % umbral tiempo ("headway") [s]
    p.Kv = 1.5; % ganancia en modo velocidad
    p.Kg = 0.4; % ganancia modo distancia
    p.Kd = 1.0; % ganancia derivativa sobre velocidad relativa
    p.jerk_max = 30; % tasa de variación de la aceleración (sobreaceleración; min sacudidas max confort) [m/s^3]

    % propios de la simulación 
    p.v_set = 25; % velocidad de crucero deseada [m/s] (90 km/h)
    p.dt = 0.002; % paso de la simulación
    esc.lead_X0 = 30; % posición inicial del líder [m]
    esc.Tmax = 22; % tiempo máx simulación 
end