function [ay_max, ax_adh] = sensibilidad(~, ay, modo, p, ax)
%SENSIBILIDAD  Modelo 2: sensibilidad a la carga del neumático.


    sin_argumentos = (nargin == 0);
    p_recibido     = (nargin >= 4) && ~isempty(p);

    if nargin < 2 || isempty(ay)
        ay = 0;
    end
    if nargin < 3 || isempty(modo)
        modo = 'traccion';
    end
    if nargin < 5 || isempty(ax)
        ax = 0;
    end
    if ~p_recibido
        p = struct();
    end
    p = completarParametros(p, p_recibido);   % avisa solo si p venía incompleto

    % ---- Límite lateral con la ax en curso ----
    ay_max = zeros(size(ax));
    for i = 1:numel(ax)
        ay_max(i) = limiteLateral(p, ax(i));
    end

    % ---- Límite longitudinal para cada ay ----
    ax_adh = zeros(size(ay));
    for i = 1:numel(ay)
        ax_adh(i) = limiteLongitudinal(abs(ay(i)), modo, p);
    end

    % ---- Demo (solo sin argumentos) ----
    if sin_argumentos
        fprintf('--- sensibilidad: demo con valores por defecto (k_mu = %.2f) ---\n', p.k_mu);
        fprintf('Limite lateral  ay_max = %.2f m/s^2  (%.3f g)\n', ay_max, ay_max/p.g);
        fprintf('Estatico (sin sensibilidad ni transferencia) = %.2f m/s^2\n', ...
                p.g*min(p.mu_d, p.mu_t));
        fprintf('Traccion  ax_adh (ay=0) = %.2f m/s^2\n', limiteLongitudinal(0, 'traccion', p));
        fprintf('Frenada   ax_adh (ay=0) = %.2f m/s^2\n', limiteLongitudinal(0, 'frenada',  p));
        for ax_demo = [-8 -4 0 4 8]
            fprintf('ay_max con ax = %+d m/s^2: %.2f m/s^2\n', ax_demo, limiteLateral(p, ax_demo));
        end
    end
end

function p = completarParametros(p, avisar)
% Rellena los campos que falten en p. h_cg, via, lltd y k_mu por defecto son supuestos.
    por_defecto = struct('m', 230, 'g', 9.81, 'ld', 0.765, 'lt', 0.765, ...
                         'mu_t', 1.5, 'h_cg', 0.28, 'via', 1.20, ...
                         'lltd', 0.50, 'k_mu', 0.12);
    campos = fieldnames(por_defecto);
    faltan = {};
    for i = 1:numel(campos)
        if ~isfield(p, campos{i})
            p.(campos{i}) = por_defecto.(campos{i});
            faltan{end+1} = campos{i};      %#ok<AGROW>
        end
    end
    if ~isfield(p, 'mu_d')
        p.mu_d = 0.95*p.mu_t;
        faltan{end+1} = 'mu_d';
    end
    if avisar && ~isempty(faltan)
        warning('sensibilidad:parametrosPorDefecto', ...
                'Faltaban campos en p; uso valores por defecto: %s', strjoin(faltan, ', '));
    end
end

function ay_max = limiteLateral(p, ax)
% Equilibrio de guiñada: Fy_d = m*ay*lt/L y Fy_t = m*ay*ld/L; manda el eje
% que satura antes. La transferencia depende de la propia ay: punto fijo.
    L  = p.ld + p.lt;
    ay = 0;
    for it = 1:80
        c  = capacidadesEjes(ax, ay, p);
        ay = min(c.F_d*L/(p.lt*p.m), c.F_t*L/(p.ld*p.m));
    end
    ay_max = ay;
end

function ax = limiteLongitudinal(ay, modo, p)
% La transferencia longitudinal depende de la propia ax: se itera.
    switch lower(modo)
        case 'traccion', s = +1;
        case 'frenada',  s = -1;
        otherwise
            error('sensibilidad:modo', ...
                  'modo debe ser ''traccion'' o ''frenada''.');
    end
    solo_trasera = s > 0 && isfield(p, 'traccion') && strcmpi(p.traccion, 'trasera');

    ax = 0;
    for it = 1:20
        c = capacidadesEjes(s*ax, ay, p);
        if solo_trasera
            F = c.F_t;
        else
            F = c.F_d + c.F_t;
        end
        ax = F/p.m;
    end
end

function c = capacidadesEjes(ax, ay, p)
% Fuerza máxima de cada eje con las cargas ya transferidas.
    L = p.ld + p.lt;
    W = p.m*p.g;

    % Transferencia longitudinal: ax > 0 pasa carga al eje trasero
    dFx = p.m*ax*p.h_cg/L;
    Fzd = max(W*p.lt/L - dFx, 0);
    Fzt = max(W*p.ld/L + dFx, 0);

    % Transferencia lateral dentro de cada eje, repartida con p.lltd
    dFy = p.m*abs(ay)*p.h_cg/p.via;
    c.F_d = capacidadEje(Fzd, p.lltd*dFy,     p.mu_d, p);
    c.F_t = capacidadEje(Fzt, (1 - p.lltd)*dFy, p.mu_t, p);
end

function F = capacidadEje(Fz_eje, dFz, mu0, p)
% mu(Fi)*Fi + mu(Fo)*Fo: rueda interior (se descarga) y exterior (se carga).
    Fi = min(max(Fz_eje/2 - dFz, 0), Fz_eje);
    Fo = Fz_eje - Fi;
    F  = muCarga(Fi, mu0, p)*Fi + muCarga(Fo, mu0, p)*Fo;
end
