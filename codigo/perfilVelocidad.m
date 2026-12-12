function [v, info] = perfilVelocidad(s, kappa, p, modelos, opc)
%PERFILVELOCIDAD  Perfil de velocidad limitado por adherencia.


    % ---- 0) Valores por defecto ----
    if nargin < 4 || isempty(modelos), modelos = struct(); end
    if nargin < 5 || isempty(opc),     opc     = struct(); end
    modelos = rellenar(modelos, struct('elipse', false, 'sensibilidad', false, ...
                                       'deriva', false));
    opc     = rellenar(opc, struct('cerrado', false, 'v_ini', 0, 'v_fin', 0, ...
                                   'v_max', Inf, 'k_seg', 1, ...
                                   'alpha_max', 6*pi/180));
    modelos.deriva = tipoDeriva(modelos.deriva);

    s     = s(:);
    kappa = kappa(:);
    N     = numel(s);
    ds    = diff(s);

    % ---- 1) Límite por curva ----
    % Los límites puros no cambian a lo largo de la pista: se calculan una vez.
    semi   = semiejes(p, modelos, opc);
    ay_lim = opc.k_seg * semi.ay_uso;
    v_lat  = sqrt(ay_lim ./ max(abs(kappa), 1e-9));   % en recta lo limita el motor o v_max
    v_lat  = min(v_lat, opc.v_max);

    v = v_lat;

    % Pista cerrada: cada pasada se hace 2 veces para que meta y salida enlacen
    nVueltas = 1 + opc.cerrado;

    % ---- 2) Pasada hacia delante (aceleración) ----
    if ~opc.cerrado
        v(1) = min(v(1), opc.v_ini);
    end
    for vuelta = 1:nVueltas
        if opc.cerrado
            v(1) = min(v(1), v(N));
        end
        for i = 1:N-1
            ay     = v(i)^2 * abs(kappa(i));
            ax_adh = limites(ay, p, modelos, semi, 'traccion');
            Fx     = min(p.Fx_drive_max, p.m*opc.k_seg*ax_adh);   % agarre o motor
            ax     = (Fx - resistencias(v(i), p)) / p.m;
            v_sig  = sqrt(max(v(i)^2 + 2*ax*ds(i), 0));          % v2^2 = v1^2 + 2*a*ds
            v(i+1) = min(v(i+1), v_sig);
        end
    end

    % ---- 3) Pasada hacia atrás (frenada) ----
    if ~opc.cerrado
        v(N) = min(v(N), opc.v_fin);
    end
    for vuelta = 1:nVueltas
        if opc.cerrado
            v(N) = min(v(N), v(1));
        end
        for i = N-1:-1:1
            ay     = v(i+1)^2 * abs(kappa(i+1));
            ax_adh = limites(ay, p, modelos, semi, 'frenada');
            Fb     = min(p.Fx_brake_max, p.m*opc.k_seg*ax_adh);
            dec    = (Fb + resistencias(v(i+1), p)) / p.m;   % al frenar las resistencias ayudan
            v(i)   = min(v(i), sqrt(v(i+1)^2 + 2*dec*ds(i)));
        end
    end
    if opc.cerrado
        v(1) = min(v(1), v(N));  v(N) = v(1);
    end

    % ---- 4) Resultados de apoyo ----
    v_med = (v(1:end-1) + v(2:end)) / 2;
    t     = [0; cumsum(ds ./ max(v_med, 1e-3))];

    info.v_lat   = v_lat;
    info.ay      = v.^2 .* abs(kappa);
    info.ax      = (v(2:end).^2 - v(1:end-1).^2) ./ (2*ds);
    info.t       = t;
    info.T       = t(end);
    info.ay_lim  = ay_lim;
    info.semi    = semi;
    info.modelos = modelos;
end

% =====================================================================
function semi = semiejes(p, modelos, opc)
% Límites puros [m/s^2]: ay_lim (lateral sin acelerar), ax_acc y ax_fren
% (en recta), f_deriva y ay_uso (lateral que usa la curva).
    if modelos.sensibilidad
        % Modelo 2: lateral con ax = 0 (vértice de la curva)
        [semi.ay_lim, ax_acc] = sensibilidad([], 0, 'traccion', p);
        [~, ax_fren]          = sensibilidad([], 0, 'frenada',  p);
        semi.ax_acc  = ax_acc;
        semi.ax_fren = ax_fren;
    else
        % Base: cargas estáticas
        [~, lim]     = elipseAdherencia(0, p);
        semi.ay_lim  = lim.ay_lim;
        semi.ax_acc  = lim.ax_lim_acc;
        semi.ax_fren = lim.ax_lim_fren;
    end

    % Modelo 3: la deriva se limita a alpha_max y la curva usa Fy(alpha_max).
    % Solo recorta el lateral de la curva (ay_uso); la elipse sigue con el pico.
    semi.f_deriva = 1;
    if ~isequal(modelos.deriva, false)
        semi.f_deriva = factorDeriva(p, modelos.deriva, opc.alpha_max);
    end
    semi.ay_uso = semi.f_deriva * semi.ay_lim;
end

% =====================================================================
function f = factorDeriva(p, tipo, alpha_max)
% Fracción del pico lateral que da el neumático a alpha_max, en cada eje con
% su carga estática; manda el eje con menor fracción.
    L   = p.ld + p.lt;
    Fzd = p.m*p.g*p.lt/L;
    Fzt = p.m*p.g*p.ld/L;

    switch tipo
        case 'brush'
            % Por eje (rueda equivalente)
            [Fy_d, lim_d] = neumaticoDerivabrush(alpha_max, Fzd, p.mu_d, p.Cad);
            [Fy_t, lim_t] = neumaticoDerivabrush(alpha_max, Fzt, p.mu_t, p.Cat);
            f_d = Fy_d / lim_d.Fy_max;
            f_t = Fy_t / lim_t.Fy_max;
        case 'pacejka'
            % Por rueda (carga del eje / 2); pasado el pico se usa el pico
            [~, inf_d] = modeloDerivaPacejka(0, Fzd/2, p.tir);
            [~, inf_t] = modeloDerivaPacejka(0, Fzt/2, p.tir);
            Fy_d = modeloDerivaPacejka(min(alpha_max, inf_d.alpha_pico), Fzd/2, p.tir);
            Fy_t = modeloDerivaPacejka(min(alpha_max, inf_t.alpha_pico), Fzt/2, p.tir);
            f_d = Fy_d / inf_d.D;
            f_t = Fy_t / inf_t.D;
    end
    f = min(f_d, f_t);
end

% =====================================================================
function tipo = tipoDeriva(tipo)
% Comprueba modelos.deriva: false, 'brush' o 'pacejka'.
    if isequal(tipo, false) || isempty(tipo)
        tipo = false;
        return
    end
    if ~ischar(tipo) && ~isstring(tipo)
        error('perfilVelocidad:deriva', ...
              'modelos.deriva debe ser false, ''brush'' o ''pacejka'' (no true).');
    end
    tipo = lower(char(tipo));
    if ~any(strcmp(tipo, {'brush', 'pacejka'}))
        error('perfilVelocidad:deriva', ...
              'modelos.deriva debe ser false, ''brush'' o ''pacejka''.');
    end
end

% =====================================================================
function ax = limites(ay, p, modelos, semi, modo)
% Aceleración longitudinal máxima por adherencia [m/s^2] con la ay dada.
% modo: 'traccion' (pasada hacia delante) | 'frenada' (hacia atrás).
    if strcmpi(modo, 'traccion')
        ax_lim = semi.ax_acc;
    else
        ax_lim = semi.ax_fren;
    end

    if modelos.elipse && ~modelos.sensibilidad
        % Modelo 1
        ax = elipseAdherencia(ay, p, modo);

    elseif modelos.elipse && modelos.sensibilidad
        % Modelos 1 + 2: ecuación de la elipse con los semiejes de la sensibilidad
        uso_lat = min(abs(ay)/semi.ay_lim, 1);
        ax      = ax_lim * sqrt(1 - uso_lat^2);

    elseif modelos.sensibilidad
        % Modelo 2: "caja" con los límites corregidos por la transferencia
        [~, ax] = sensibilidad([], ay, modo, p);

    else
        % Base: lateral y longitudinal independientes
        ax = ax_lim;
    end
end

% =====================================================================
function R = resistencias(v, p)
% Resistencias al avance [N], las mismas que pasoDinamico.
    R = 0.5*p.rho*p.Cd*p.Af*v^2 + p.fr*p.m*p.g*cos(p.theta) + p.m*p.g*sin(p.theta);
end

% =====================================================================
function a = rellenar(a, def)
% Copia en 'a' los campos de 'def' que 'a' no tenga.
    campos = fieldnames(def);
    for k = 1:numel(campos)
        if ~isfield(a, campos{k})
            a.(campos{k}) = def.(campos{k});
        end
    end
end
