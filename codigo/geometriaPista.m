function [s, kappa, P] = geometriaPista(puntos, cerrado)
%GEOMETRIAPISTA  Distancia recorrida y curvatura en cada punto de una pista.


    if nargin < 2 || isempty(cerrado)
        cerrado = false;
    end

    P = puntos(:, 1:2);

    % ---- 1) Quitar puntos repetidos seguidos (tramos de 0 m) ----
    d = hypot(diff(P(:,1)), diff(P(:,2)));
    P = P([true; d > 1e-9], :);

    % ---- 2) Cerrar la vuelta (una sola copia del primer punto) ----
    if cerrado
        if hypot(P(end,1) - P(1,1), P(end,2) - P(1,2)) < 1e-9
            P(end, :) = [];
        end
        P = [P; P(1, :)];
    end
    N = size(P, 1);

    % ---- 3) Distancia acumulada ----
    ds = hypot(diff(P(:,1)), diff(P(:,2)));
    s  = [0; cumsum(ds)];

    % ---- 4) Curvatura ----
    kappa = zeros(N, 1);
    if cerrado
        % Vecinos circulares: el anterior del primero es el último
        M = N - 1;                            % puntos distintos (sin la copia)
        for i = 1:M
            A = P(mod(i-2, M) + 1, :);
            B = P(i, :);
            C = P(mod(i, M) + 1, :);
            kappa(i) = curvatura3(A, B, C);
        end
        kappa(N) = kappa(1);
    elseif N >= 3
        for i = 2:N-1
            kappa(i) = curvatura3(P(i-1,:), P(i,:), P(i+1,:));
        end
        kappa(1) = kappa(2);                  % extremos: copia del vecino
        kappa(N) = kappa(N-1);
    end
end

function k = curvatura3(A, B, C)
% Curvatura (con signo) de la circunferencia que pasa por A, B y C.
    a = hypot(B(1)-A(1), B(2)-A(2));
    b = hypot(C(1)-B(1), C(2)-B(2));
    c = hypot(C(1)-A(1), C(2)-A(2));
    cruz = (B(1)-A(1))*(C(2)-B(2)) - (B(2)-A(2))*(C(1)-B(1));   % 2*área con signo
    den  = a*b*c;
    if den < 1e-12
        k = 0;                                % puntos casi coincidentes
    else
        k = 2*cruz/den;
    end
end
