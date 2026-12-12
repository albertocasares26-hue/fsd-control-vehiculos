function [ax_max, lim] = elipseAdherencia(ay, p, modo)
%ELIPSEADHERENCIA  Modelo 1: elipse de adherencia combinada.


    if nargin < 3 || isempty(modo)
        modo = 'traccion';
    end

    % ---- 1) Semiejes de la elipse (cargas estáticas, como pasoDinamico) ----
    L   = p.ld + p.lt;
    Fzd = p.m*p.g*p.lt/L;          % eje delantero [N]
    Fzt = p.m*p.g*p.ld/L;          % eje trasero   [N]

    % Longitudinal: suma de los dos ejes (reparto ideal de frenada)
    ax_tot = (p.mu_d*Fzd + p.mu_t*Fzt)/p.m;

    % Lateral en curva estacionaria: cada eje pide Fy/Fz = ay/g, así que
    % el eje con menos mu satura primero y fija el límite del coche.
    ay_lim = p.g*min(p.mu_d, p.mu_t);

    kx = 1;
    if isfield(p, 'kx_elipse'), kx = p.kx_elipse; end

    % Frenada: frenan los dos ejes
    ax_lim_fren = kx*ax_tot;

    % Tracción: solo cuentan los ejes motrices (por defecto, total)
    tipo = 'total';
    if isfield(p, 'traccion'), tipo = lower(p.traccion); end
    switch tipo
        case 'total'
            ax_lim_acc = kx*ax_tot;
        case 'trasera'
            ax_lim_acc = kx*p.mu_t*Fzt/p.m;
        case 'delantera'
            ax_lim_acc = kx*p.mu_d*Fzd/p.m;
        otherwise
            error('elipseAdherencia:traccion', ...
                  'p.traccion debe ser ''total'', ''trasera'' o ''delantera''.');
    end

    switch lower(modo)
        case 'traccion'
            ax_lim = ax_lim_acc;
        case 'frenada'
            ax_lim = ax_lim_fren;
        otherwise
            error('elipseAdherencia:modo', ...
                  'modo debe ser ''traccion'' o ''frenada''.');
    end

    % ---- 2) Ecuación de la elipse ----
    % uso_lat saturado a 1: si la curva pide más de lo que hay, ax = 0 (no complejo)
    uso_lat = min(abs(ay)/ay_lim, 1);
    ax_max  = ax_lim .* sqrt(1 - uso_lat.^2);

    lim.ay_lim      = ay_lim;
    lim.ax_lim_acc  = ax_lim_acc;
    lim.ax_lim_fren = ax_lim_fren;
    lim.ay_excedido = abs(ay) > ay_lim;
end
