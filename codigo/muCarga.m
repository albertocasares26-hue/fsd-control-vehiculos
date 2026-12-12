function mu = muCarga(Fz, mu0, p)
%MUCARGA  Coeficiente de fricción en función de la carga normal de la rueda.


    Fz0 = p.m*p.g/4;
    ley = 'lineal';
    if isfield(p, 'ley_mu'), ley = p.ley_mu; end

    switch lower(ley)
        case 'lineal'
            mu = max(mu0 .* (1 - p.k_mu .* (Fz - Fz0) ./ Fz0), 0);   % mu no negativo
        case 'potencia'
            mu = mu0 .* (max(Fz, 1e-3) ./ Fz0) .^ (-p.k_mu);         % evita 0^(-k)
        otherwise
            error('muCarga:ley', ...
                  'ley_mu debe ser ''lineal'' o ''potencia''.');
    end
end
