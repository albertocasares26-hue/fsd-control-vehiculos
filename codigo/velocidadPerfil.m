function v_ref = velocidadPerfil(perfil, X, Y, vx)
%VELOCIDADPERFIL  Velocidad de referencia del perfil para la posición del coche.


    % ---- 1) Punto de la pista más cercano ----
    d2 = (perfil.P(:,1) - X).^2 + (perfil.P(:,2) - Y).^2;
    [~, i] = min(d2);

    % ---- 2) Ventana de anticipación s0..s1 ----
    t_ant = 0;
    if isfield(perfil, 't_ant'), t_ant = perfil.t_ant; end
    s0 = perfil.s(i);
    s1 = s0 + max(vx, 0)*t_ant;

    s = perfil.s(:);  v = perfil.v(:);
    L = s(end);
    if perfil.cerrado
        % Se añade una segunda vuelta para que la ventana pueda cruzar la meta
        s = [s; s(2:end) + L];
        v = [v; v(2:end)];
    else
        s1 = min(s1, L);
    end

    % ---- 3) Mínimo del perfil en la ventana (extremos interpolados + puntos interiores) ----
    dentro = (s > s0) & (s < s1);
    v_ref  = min([interp1(s, v, s0); interp1(s, v, s1); v(dentro)]);
end
