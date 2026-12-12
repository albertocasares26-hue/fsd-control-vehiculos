function [Fy, lim] = neumaticoDerivabrush(alpha, Fz, mu, C)
%NEUMATICODERIVABRUSH  Modelo 3 (brush): fuerza lateral de un eje frente a la deriva.


    % Fuerza máxima del eje (eps evita dividir por 0 si el eje no tiene carga)
    Fmax = max(mu.*Fz, eps);

    % Ángulo donde la cúbica llega al máximo
    alpha_sat = 3*Fmax./C;

    % Más allá del pico la fuerza se mantiene en Fmax
    a  = min(abs(alpha), alpha_sat);
    Fy = sign(alpha) .* ( C.*a ...
                          - (C.^2./(3*Fmax)).*a.^2 ...
                          + (C.^3./(27*Fmax.^2)).*a.^3 );
    lim.Fy_max    = Fmax;
    lim.alpha_sat = alpha_sat;
    lim.C         = C;
end
