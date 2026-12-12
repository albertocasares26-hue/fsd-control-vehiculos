function z_next = pasoDinamicoReal(z, u, p, dt)
%PASODINAMICOREAL  pasoDinamico con los límites de adherencia del modelo 2.
%
%   Mismo modelo de bicicleta, mismos estados y mismas ecuaciones del
%   movimiento que pasoDinamico. Solo cambia el bloque "Límites de
%   adherencia":
%     p.sens = false (o sin definir) -> cargas estáticas, idéntico a pasoDinamico
%     p.sens = true                  -> cargas con transferencia longitudinal y
%                                       lateral y mu(Fz) (modelo 2)
%   Parámetros extra con p.sens = true: p.h_cg, p.via, p.lltd, p.k_mu y,
%   opcional, p.ley_mu (ver muCarga.m).

    Fx = u(1);
    delta = u(2);
    X = z(1);
    Y = z(2);
    psi = z(3);
    vx = z(4);
    vy = z(5);
    r = z(6);
    L = p.ld + p.lt;

    vx_c = max(vx, 1.0); % velocidad corregida para no dividir por 0.

    % ángulos de deriva y fuerzas laterales
    alpha_d = delta - (vy + p.ld*r)/vx_c;
    alpha_t = - (vy - p.lt*r)/vx_c;
    % modelo lineal del neumático (simplificación)
    Fyd = p.Cad*alpha_d;
    Fyt = p.Cat*alpha_t;

    % Resistencias (se calculan antes porque la transferencia las necesita)
    Ra = 0.5*p.rho*p.Cd*p.Af*vx^2;
    Rr = p.fr*p.m*p.g*cos(p.theta);
    Rg = p.m*p.g*sin(p.theta);

    %% Límites de adherencia
    % Base: cargas estáticas (lo mismo que pasoDinamico)
    Fzd = p.m*p.g*p.lt/L;
    Fzt = p.m*p.g*p.ld/L;
    Fymax_d = p.mu_d*Fzd;
    Fymax_t = p.mu_t*Fzt;
    Fx_max  = Fymax_d + Fymax_t;

    if isfield(p, 'sens') && p.sens
        % 1) Aceleraciones para la transferencia, sin lazo algebraico:
        %    ax con el Fx pedido recortado por el agarre estático; ay = vx*r.
        Fx_est = max(min(Fx, Fx_max), -Fx_max);
        ax_est = (Fx_est - Ra - sign(vx)*Rr - Rg)/p.m;
        ay_est = vx*r;

        % 2) Transferencia longitudinal (ax > 0 pasa carga al eje trasero)
        dFx = p.m*ax_est*p.h_cg/L;
        Fzd = max(Fzd - dFx, 0);
        Fzt = max(Fzt + dFx, 0);

        % 3) Transferencia lateral dentro de cada eje y capacidad con mu(Fz)
        dFy = p.m*abs(ay_est)*p.h_cg/p.via;
        Fymax_d = capacidadEje(Fzd, p.lltd*dFy,     p.mu_d, p);
        Fymax_t = capacidadEje(Fzt, (1-p.lltd)*dFy, p.mu_t, p);
        Fx_max  = Fymax_d + Fymax_t;
    end

    % Saturaciones (igual que pasoDinamico, con los límites de arriba)
    Fyd = max(min(Fyd, Fymax_d), -Fymax_d);
    Fyt = max(min(Fyt, Fymax_t), -Fymax_t);
    Fx  = max(min(Fx, Fx_max), -Fx_max);

    % ecuaciones del movimiento (sin cambios respecto a pasoDinamico)
    ax = (Fx - Ra - sign(vx)*Rr - Rg)/p.m + vy*r;
    ay = (Fyd + Fyt)/p.m - vx*r;
    dr = (p.ld*Fyd - p.lt*Fyt)/p.Iz;

    vx_next = max(vx + ax*dt,0);
    vy_next = vy + ay*dt;
    r_next = r + dr*dt;
    X_next = X + (vx*cos(psi)-vy*sin(psi))*dt;
    Y_next = Y + (vx*sin(psi)+vy*cos(psi))*dt;
    psi_next = psi + r*dt;

    z_next = [X_next; Y_next; psi_next; vx_next; vy_next; r_next];
end

function F = capacidadEje(Fz_eje, dFz, mu0, p)
% mu(Fi)*Fi + mu(Fo)*Fo: carga del eje repartida entre rueda interior
% (se descarga) y exterior (se carga), con mu(Fz) de muCarga.m.
    Fi = min(max(Fz_eje/2 - dFz, 0), Fz_eje);
    Fo = Fz_eje - Fi;
    F  = muCarga(Fi, mu0, p)*Fi + muCarga(Fo, mu0, p)*Fo;
end