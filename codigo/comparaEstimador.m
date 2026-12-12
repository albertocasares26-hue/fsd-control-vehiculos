function comp = comparaEstimador(p, centro, n_sem)
%COMPARAESTIMADOR  Compara el EKF original de la P5 con el mejorado en una vuelta completa.


    if nargin < 3, n_sem = 5; end

    p.Q_P5 = diag([0.02, 0.02, 0.005, 0.10].^2);   % Q original de la P5

    esc_nombre = {'Normal', 'Sesgo giróscopo 0,02 rad/s', 'Corte GPS 1 s'};
    est_nombre = {'EKF P5', 'EKF mejorado'};
    est_fun    = {@estimadorEstadoP5, @estimadorEstado};

    ekf_med = zeros(3,2); ekf_max = zeros(3,2);
    ect_med = zeros(3,2); ect_max = zeros(3,2); t_vuelta = zeros(3,2);
    sale    = zeros(3,2);

    for e = 1:3
        pe = p;
        if e == 2, pe.gyro_bias = 0.02; end
        if e == 3, pe.gps_corte = [3 4]; end
        for j = 1:2
            r = zeros(n_sem, 5);
            for sem = 1:n_sem
                rng(sem);
                h = vueltaConEKF(pe, centro, est_fun{j});
                r(sem,:) = [mean(h.e_ekf), max(h.e_ekf), mean(abs(h.ect)), ...
                            max(abs(h.ect)), h.t(end)];
            end
            ekf_med(e,j) = mean(r(:,1));  ekf_max(e,j)  = mean(r(:,2));
            ect_med(e,j) = mean(r(:,3));  ect_max(e,j)  = max(r(:,4));   % el peor caso
            t_vuelta(e,j) = mean(r(:,5));
            sale(e,j) = sum(r(:,4) > 1.5);                                % semiancho de pista
            fprintf('%-28s %-13s EKF medio %.3f m | error lateral medio %.3f m, máx %.2f m | vuelta %.2f s | se sale %d/%d\n', ...
                    esc_nombre{e}, est_nombre{j}, ekf_med(e,j), ect_med(e,j), ect_max(e,j), t_vuelta(e,j), sale(e,j), n_sem);
        end
    end

    % ---- Tabla ----
    Escenario = repelem(esc_nombre', 2, 1);
    Estimador = repmat(est_nombre', 3, 1);
    tr = @(M) reshape(M.', [], 1);
    comp = table(Escenario, Estimador, tr(ekf_med), tr(ekf_max), tr(ect_med), tr(ect_max), ...
                 tr(t_vuelta), tr(sale), 'VariableNames', {'Escenario', 'Estimador', ...
                 'EKF_medio_m', 'EKF_max_m', 'ect_medio_m', 'ect_max_m', 't_vuelta_s', 'salidas'});
    disp(comp)

    % ---- Figura ----
    figure('Name', 'Comparación del estimador', 'Position', [100 100 900 360]);
    subplot(1,2,1);
    bar(ekf_med); grid on;
    set(gca, 'XTickLabel', esc_nombre);
    ylabel('Error medio del EKF [m]'); legend(est_nombre, 'Location', 'northwest');
    title('Error de posición estimada');
    subplot(1,2,2);
    bar(ect_max); grid on; hold on;
    yline(1.5, 'r--', 'Borde de pista');
    set(gca, 'XTickLabel', esc_nombre);
    ylabel('Error lateral máximo [m]'); legend(est_nombre, 'Location', 'northwest');
    title('Peor salida de la línea central');
end

function h = vueltaConEKF(p, centro, estimador)
% Una vuelta con el estado estimado (bucle de simularE5 sin obstáculo).
    dt = p.dt;
    dir0 = atan2(centro(2,2)-centro(1,2), centro(2,1)-centro(1,1));
    z = [centro(1,1); centro(1,2); dir0; p.v_set*0.5; 0; 0];

    mem_e.xh = z(1:4);  mem_e.P = diag([1 1 0.2 1]);
    mem_l.Fx_prev = 0;  mem_a.idx = 1;  u = [0; 0];

    Nmax = round(40/dt);
    E = zeros(1,Nmax); ECT = zeros(1,Nmax);
    salio = false;  k_fin = Nmax;
    for k = 1:Nmax
        med = sensores(z, u, p, k);
        [est, mem_e] = estimador(med, u, p, mem_e, dt);
        v_ref = p.v_set;
        if isfield(p, 'perfil'), v_ref = velocidadPerfil(p.perfil, est.X, est.Y, est.vx); end
        ref.v_set = v_ref;  ref.lead_X = est.X + 1e6;  ref.lead_vx = v_ref;
        [Fx, mem_l]    = controlLongitudinal(est, ref, p, mem_l);
        [delta, mem_a] = controlLateral(est, centro, p, mem_a);
        u = [Fx; delta];
        z = pasoDinamico(z, u, p, dt);

        E(k)   = hypot(z(1) - est.X, z(2) - est.Y);
        ECT(k) = errorLateral(z(1), z(2), centro);

        % Fin de vuelta: se aleja más de 10 m de la salida y vuelve a menos de 2 m
        d0 = hypot(z(1) - centro(1,1), z(2) - centro(1,2));
        if ~salio && d0 > 10, salio = true; end
        if salio && d0 < 2, k_fin = k; break; end
    end
    f = 1:k_fin;
    h.e_ekf = E(f);  h.ect = ECT(f);  h.t = (f-1)*dt;
end
