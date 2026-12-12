function [est, mem] = estimadorEstado(med, u, p, mem, dt)
%ESTIMADORESTADO  EKF que fusiona GPS + IMU (P5), con dos mejoras:


    % 1 - ESTIMACIÓN ANTERIOR
    if numel(mem.xh) == 4
        mem.xh = [mem.xh; 0];
        mem.P  = blkdiag(mem.P, p.P0_sesgo);
    end
    xh = mem.xh;  P = mem.P;
    X = xh(1); Y = xh(2); psi = xh(3); vx = xh(4); b = xh(5);

    % 2 - PREDICCIÓN CON LA IMU
    r = med.gyro - b;                  % giro corregido con el sesgo estimado
    a = med.acc;

    % vy en régimen estacionario (eje trasero lineal): vy = r*(lt - m*ld*vx^2/(Cat*L))
    L   = p.ld + p.lt;
    vy  = r*(p.lt - p.m*p.ld*vx^2/(p.Cat*L));
    dvy = -2*r*p.m*p.ld*vx/(p.Cat*L);  % d(vy)/d(vx), para el jacobiano

    c = cos(psi);  s = sin(psi);
    xh_pred = [X + (vx*c - vy*s)*dt;
               Y + (vx*s + vy*c)*dt;
               psi + r*dt;
               vx + a*dt;
               b];                     % el sesgo se supone casi constante

    % 2.1 - JACOBIANO F
    F = [1, 0, (-vx*s - vy*c)*dt, (c - s*dvy)*dt, 0;
         0, 1, ( vx*c - vy*s)*dt, (s + c*dvy)*dt, 0;
         0, 0, 1,                 0,              -dt;
         0, 0, 0,                 1,              0;
         0, 0, 0,                 0,              1];
    P_pred = F*P*F.' + p.Q;

    % 3 - CORRECCIÓN CON GPS
    if med.hay_gps
        z = [med.gps_X; med.gps_Y];
        H = [1 0 0 0 0; 0 1 0 0 0];
        y = z - H*xh_pred;                 % innovación
        S = H*P_pred*H.' + p.R;            % covarianza de la innovación
        K = P_pred*H.'/S;                  % ganancia de Kalman
        xh = xh_pred + K*y;
        P  = (eye(5) - K*H)*P_pred;
    else
        xh = xh_pred;  P = P_pred;         % sin GPS, solo predicción
    end

    mem.xh = xh;  mem.P = P;

    % Salida con la forma que esperan los controladores
    est.X   = xh(1);
    est.Y   = xh(2);
    est.psi = xh(3);
    est.vx  = xh(4);
    est.vy  = vy;
    est.r   = med.gyro - xh(5);
end
