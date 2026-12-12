function [delta, mem] = controlLateral(est, path, p, mem)
% Implementación: Pure Pursuit (Coulter, 1992)
% mem.idx = índice del último punto objetivo (progreso sobre el camino).
    x = est.X;  y = est.Y;  psi = est.psi;  vx = est.vx;
    L  = p.ld + p.lt;
    Ld = p.Ld0 + p.kLd*max(vx,0); % distancia de anticipación

    % Punto objetivo sobre el camino, ~Ld por delante (búsqueda con memoria) 
    [tx, ty, mem.idx] = buscarPuntoAdelante(path, x, y, Ld, mem.idx);

    % Geometría Pure Pursuit 
    alpha = atan2(ty - y, tx - x) - psi; % ángulo al punto objetivo
    alpha = atan2(sin(alpha), cos(alpha)); % normaliza a [-pi, pi]
    delta = atan2(2*L*sin(alpha), Ld); % relación de Pure Pursuit

    delta = max(min(delta, p.delta_max), -p.delta_max);
end