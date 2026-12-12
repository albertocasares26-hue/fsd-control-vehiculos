function [Fx, mem] = controlLongitudinal(est, ref, p, mem)
    vx = est.vx; 

    %% ley ACC --> CONTROL DE ALTO NIVEL
    d_des = p.d0 + p.h*vx; % distancia deseada
    e_gap = (ref.lead_X - est.X) - d_des; % error del gap/espacio entre vehículos
    
    % MODO VELOCIDAD
    a_vel = p.Kv*(ref.v_set - vx); % controlador proporcional sencillo

    % MODO DISTANCIA
    a_gap = p.Kg*e_gap + p.Kd*(ref.lead_vx - vx); % controlador PD

    % CONMUTADOR
    a_des = min(a_vel, a_gap); % me quedo con la más conservadora

    %% CONTROL A BAJO NIVEL --> de la aceleración a la fuerza
    % vamos a incluir prealimentación (control anticipativo; "feedforward control")
    Fx = p.m*a_des + 0.5*p.rho*p.Cd*p.Af*vx^2 + sign(vx)*p.fr*p.m*p.g; 

    %% SATURACIÓN
    Fx = min(max(Fx, -p.Fx_brake_max), p.Fx_drive_max); 

    %% JERK/TASA DE VARIACIÓN DE LA ACELERACIÓN
    dFx = p.jerk_max*p.m*p.dt; 

    Fx = mem.Fx_prev + max(min(Fx - mem.Fx_prev, dFx), -dFx);
    mem.Fx_prev = Fx;

end