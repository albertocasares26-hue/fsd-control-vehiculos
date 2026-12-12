function animarSim(nombre_sim, prueba, varargin)
%ANIMARSIM  Animación de una prueba de una simulación guardada.


    op = struct('paso', [], 'seguir', [], 'gif', '', 'video', '', 'comparar', '');
    for i = 1:2:numel(varargin), op.(varargin{i}) = varargin{i+1}; end

    % --- Cargar la simulación ---
    archivo = fullfile(fileparts(which('perfilVelocidad')), 'resultados', 'resultados_perfil.mat');
    R = load(archivo);
    sims = R.resultados.practicas;
    if ~isfield(sims, nombre_sim)
        error('No hay ''%s'' en %s. Hay: %s', nombre_sim, archivo, strjoin(fieldnames(sims)', ', '));
    end
    S = sims.(nombre_sim);
    if ~isfield(S, prueba), error('''%s'' no es una prueba guardada (E1..E5).', prueba); end
    D = S.(prueba);
    if ~isfield(D, 'p')
        error(['%s se guardó antes de añadir las animaciones (no tiene p, pista...). ', ...
               'Vuelve a ejecutar el principal con nombre_sim = ''%s'' y su misma configuración.'], ...
               nombre_sim, nombre_sim);
    end
    if ~isempty(op.video) && ~any(strcmp(prueba, {'E3', 'E5'}))
        warning('''video'' solo existe en E3 y E5; para %s usa ''gif''.', prueba);
    end

    % --- Opciones nombre-valor para animarE3/animarE5 (solo las que se han dado) ---
    nv = {};
    if ~isempty(op.paso),   nv = [nv {'paso',   op.paso}];   end
    if ~isempty(op.seguir), nv = [nv {'seguir', op.seguir}]; end
    if ~isempty(op.gif),    nv = [nv {'gif',    op.gif}];    end
    if ~isempty(op.video),  nv = [nv {'video',  op.video}];  end

    switch prueba
        case 'E1'
            perfil = [];                                                               % sin perfil (sim00, sim09)
            if isfield(D, 'perfil') && isfield(D.perfil, 's'), perfil = D.perfil; end
            animarE1(D.hist, D.p, D.ctrl, op.paso, op.seguir, op.gif, perfil);
        case 'E2'
            animarE2(D.hist, D.geom, D.p, op.paso, op.seguir, op.gif, D.histCin);      % dinámico + cinemático
        case 'E3'
            args = {'Ld', 'auto', 'nombres', {nombre_sim, op.comparar}};
            if ~isempty(op.comparar)
                if ~isfield(sims, op.comparar), error('No hay ''%s'' para comparar.', op.comparar); end
                args = [args {'hist2', sims.(op.comparar).E3.hist}];
            end
            if isfield(D, 'perfil') && isfield(D.perfil, 'semi')                       % límite lateral del perfil
                args = [args {'ay_uso', D.perfil.semi.ay_uso}];
            end
            animarE3(D.hist, D.pista.centro, D.pista.cono_izq, D.pista.cono_der, D.p, args{:}, nv{:});
        case 'E4'
            animarE4(D.hist, D.p, op.paso, op.seguir, op.gif);
        case 'E5'
            animarE5(D.hist, D.pista.centro, D.pista.cono_izq, D.pista.cono_der, D.obst, D.p, nv{:});
        otherwise
            error('prueba debe ser ''E1'', ''E2'', ''E3'', ''E4'' o ''E5''.');
    end
end
