function [Fy, info] = modeloDerivaPacejka(alpha, Fz, tir)
%MODELODERIVAPACEJKA  Modelo de deriva: fuerza lateral de UNA rueda con la


    % ---- Demo si se ejecuta sin argumentos (botón Run) -------------------
    if nargin == 0
        demo();
        if nargout > 0, Fy = []; info = []; end
        return
    end

    % ---- 1) Coeficientes del neumático ----------------------------------
    % Se acepta p entero o p.tir, para que la llamada sea cómoda desde
    % cualquier script. Los campos que falten se rellenan con TU Delft.
    if nargin < 3 || isempty(tir)
        tir = struct();
    end
    if isfield(tir, 'tir')
        tir = tir.tir;
    end
    tir = completarCoeficientes(tir, true);   % true: avisar si falta alguno

    % ---- 2) Carga: no puede ser negativa (rueda en el aire = 0 N) --------
    Fz  = max(Fz, 0);
    dfz = (Fz - tir.Fz0) ./ tir.Fz0;     % cuánto se aparta de la carga nominal (adimensional)

    % ---- 3) Factores de la Magic Formula -------------------------------
    % C: forma. Fija el "techo" de la curva: con C > 1 hay pico y caída.
    C  = tir.pCy1;

    % mu: agarre. Baja al subir la carga (pDy2 < 0) -> sensibilidad a la carga.
    % Se limita a >= 0 por si se extrapola a cargas muy altas.
    mu = max(tir.pDy1 + tir.pDy2 .* dfz, 0);

    % D: pico de fuerza [N] = agarre por carga. Es el límite de adherencia.
    D  = mu .* Fz;

    % E: curvatura cerca del pico. Debe ser <= 1 (si no, la curva se deforma).
    E  = min(tir.pEy1 + tir.pEy2 .* dfz, 1);

    % Ka: rigidez de deriva [N/rad] = pendiente inicial de la curva. Crece con
    % la carga pero cada vez menos (forma de seno de atan). Se usa |pKy1|
    % porque el ensayo da pKy1 < 0 (otro convenio de signos).
    Ka = abs(tir.pKy1) .* tir.Fz0 .* sin(tir.pKy4 .* atan(Fz ./ (tir.pKy2 .* tir.Fz0)));

    % B: rigidez "de la fórmula". Se elige para que la pendiente en el
    % origen (B·C·D) sea exactamente Ka. Se evita dividir por 0 si D = 0.
    B  = Ka ./ (C .* max(D, eps));

    % ---- 4) La Magic Formula -------------------------------------------
    %   Fy = D·sin( C·atan( B·α − E·(B·α − atan(B·α)) ) )
    % Es impar en alpha (sin y atan son impares): alpha < 0 da Fy < 0 sola.
    Ba = B .* alpha;
    Fy = D .* sin(C .* atan(Ba - E .* (Ba - atan(Ba))));

    % ---- 5) Información extra (solo si se pide, para no gastar tiempo) ---
    if nargout > 1
        info.mu = mu;   info.D = D;   info.C = C;   info.E = E;
        info.Ka = Ka;   info.B = B;
        info.alpha_pico = anguloPico(B, C, E);
    end
end

% =====================================================================
function a_pico = anguloPico(B, C, E)
% Ángulo de deriva al que Fy es máxima.
% El pico está donde C·atan(x) = pi/2, con x = u − E·(u − atan(u)), u = B·α.
% Es decir, x = tan(pi/(2C)). Se despeja u con Newton (la función es
% creciente si E <= 1, así que converge sin problemas).
    if C <= 1
        a_pico = Inf(size(B));             % sin pico: la curva sólo crece
        return
    end
    xp = tan(pi/(2*C));
    u  = xp .* ones(size(E));              % punto de partida
    for it = 1:30
        g  = (1 - E).*u + E.*atan(u) - xp; % ecuación a anular
        dg = (1 - E) + E./(1 + u.^2);      % su derivada
        u  = u - g./dg;
    end
    a_pico = u ./ B;
end

% =====================================================================
function tir = completarCoeficientes(tir, avisar)
% Rellena los coeficientes que falten con los del neumático de TU Delft
% (Harsh y Shyrokau, 2019) y avisa de cuáles, para no usarlos sin saberlo.
    def = struct('Fz0', 600, 'pCy1', 1.3318, 'pDy1', 1.6502, 'pDy2', -0.14737, ...
                 'pEy1', 0.5, 'pEy2', -9.1214e-7, 'pKy1', -85, 'pKy2', 5, ...
                 'pKy4', 1.7923);
    campos = fieldnames(def);
    faltan = {};
    for i = 1:numel(campos)
        if ~isfield(tir, campos{i})
            tir.(campos{i}) = def.(campos{i});
            faltan{end+1} = campos{i};      %#ok<AGROW>
        end
    end
    if avisar && ~isempty(faltan)
        warning('modeloDerivaPacejka:coeficientesPorDefecto', ...
                'Faltaban coeficientes en tir; uso los de TU Delft: %s', strjoin(faltan, ', '));
    end
end

% =====================================================================
function demo()
% Demo: curva de Pacejka con el neumático de TU Delft y el coche del proyecto
% (230 kg, 4 ruedas), comparada con la recta recortada de las prácticas.
    tir = completarCoeficientes(struct(), false);   % demo: sin aviso
    m = 230;  g = 9.81;
    Fz_est = m*g/4;                               % carga estática por rueda [N]

    alpha = linspace(-20, 20, 801)*pi/180;        % deriva [rad]

    % Info en carga estática
    [~, inf0] = modeloDerivaPacejka(0, Fz_est, tir);
    fprintf('--- modeloDerivaPacejka: demo (neumático TU Delft, carga %.0f N/rueda) ---\n', Fz_est);
    fprintf('mu          = %.3f\n', inf0.mu);
    fprintf('Pico D      = %.0f N\n', inf0.D);
    fprintf('Rigidez Ka  = %.0f N/rad por rueda (%.0f por eje)\n', inf0.Ka, 2*inf0.Ka);
    fprintf('B = %.2f  C = %.3f  E = %.3f\n', inf0.B, inf0.C, inf0.E);
    fprintf('Pico a      = %.1f grados de deriva\n', inf0.alpha_pico*180/pi);

    figure('Name', 'modeloDerivaPacejka · demo', 'Color', 'w');

    % (1) Pacejka frente a la recta recortada, a carga estática
    subplot(1, 2, 1); hold on; grid on;
    Fy_pac = modeloDerivaPacejka(alpha, Fz_est, tir);
    Fy_lin = max(min(inf0.Ka*alpha, inf0.D), -inf0.D);   % modelo de las prácticas
    plot(alpha*180/pi, Fy_pac, 'b', 'LineWidth', 1.6);
    plot(alpha*180/pi, Fy_lin, 'r--', 'LineWidth', 1.2);
    xlabel('\alpha [grados]'); ylabel('F_y [N]');
    title(sprintf('Una rueda, F_z = %.0f N', Fz_est));
    legend('Pacejka', 'Recta recortada (prácticas)', 'Location', 'southeast');

    % (2) Efecto de la carga
    subplot(1, 2, 2); hold on; grid on;
    cargas = [200 Fz_est 900];
    for k = 1:numel(cargas)
        plot(alpha*180/pi, modeloDerivaPacejka(alpha, cargas(k), tir), 'LineWidth', 1.4);
    end
    xlabel('\alpha [grados]'); ylabel('F_y [N]');
    title('Efecto de la carga vertical');
    legend(compose('F_z = %.0f N', cargas), 'Location', 'southeast');
end
