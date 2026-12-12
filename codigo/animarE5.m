function animarE5(hist, centro, cono_izq, cono_der, obst, p, varargin)
% ANIMARE5  Animación "3D" de la prueba E5 (P5: EKF + frenado de emergencia por TTC).
    op = struct('seguir', false, 'paso', 25, 'gif', '', 'video', '', 'fps', 30, 'nGps', 15);
    for i = 1:2:numel(varargin), op.(varargin{i}) = varargin{i+1}; end
    cV = [0.3 0.3 0.3];  cE = [0.85 0 0.85];  cRef = [0 0.6 0];  cG = [1 0.5 0];
    err = hypot(hist.X - hist.Xh, hist.Y - hist.Yh);
    kG  = find(~isnan(hist.gps_X));                          % instantes con fijo GPS
    k_aeb = find(hist.stop, 1);

    %% Escena
    fig = figure('Color','w','Name','E5 · EKF + AEB 3D','WindowStyle','normal','Visible','on');
    vid = [];
    if ~isempty(op.video)
        dt0 = hist.t(2) - hist.t(1);
        op.paso = max(1, round(1/(op.fps*dt0)));
        set(fig, 'Units','pixels', 'Position', [50 50 1280 720], 'Resize','off');
        [~,~,ext] = fileparts(op.video);
        if strcmpi(ext, '.avi'), perfil = 'Motion JPEG AVI'; else, perfil = 'MPEG-4'; end
        vid = VideoWriter(op.video, perfil);
        vid.FrameRate = 1/(op.paso*dt0);
        if strcmp(perfil, 'MPEG-4'), vid.Quality = 95; end
        open(vid);
    end
    ax = axes('Parent', fig, 'Position', [0.05 0.36 0.9 0.58]); hold(ax,'on'); axis(ax,'equal');
    xr = [min([cono_izq(:,1); cono_der(:,1)]) max([cono_izq(:,1); cono_der(:,1)])] + [-5 5];
    yr = [min([cono_izq(:,2); cono_der(:,2)]) max([cono_izq(:,2); cono_der(:,2)])] + [-5 5];
    axis(ax, [xr yr 0 4]);
    if op.seguir, axis(ax,'off'); else, view(ax, -20, 55); grid(ax,'on'); xlabel(ax,'X [m]'); ylabel(ax,'Y [m]'); end

    patch(ax, xr([1 2 2 1]), yr([1 1 2 2]), [0 0 0 0], [0.85 0.85 0.85], 'EdgeColor','none', 'HandleVisibility','off');
    hI = scatter3(ax, cono_izq(:,1), cono_izq(:,2), 0.05*ones(size(cono_izq,1),1), 15, [0 0.3 0.9],  'filled');
    hD = scatter3(ax, cono_der(:,1), cono_der(:,2), 0.05*ones(size(cono_der,1),1), 15, [0.95 0.8 0], 'filled');
    cc = [centro; centro(1,:)];
    hR = plot3(ax, cc(:,1), cc(:,2), 0.02*ones(size(cc,1),1), '--', 'Color', cRef, 'LineWidth', 1.2);

    % Obstáculo (cubo de 1 m, solo visual)
    [Xo, Yo, Zo] = ndgrid(obst.X + [-0.5 0.5], obst.Y + [-0.5 0.5], [0 1]);
    F = [1 2 4 3; 5 6 8 7; 1 2 6 5; 3 4 8 7; 1 3 7 5; 2 4 8 6];
    hO = patch(ax, 'Vertices', [Xo(:) Yo(:) Zo(:)], 'Faces', F, 'FaceColor', [0.9 0 0], 'FaceAlpha', 0.9);

    % Coches: verdadero y estimado
    [tfV, luzV] = crearCoche(ax, p, cV, 0.85);
    [tfE, ~]    = crearCoche(ax, p, cE, 0.25);
    trV = plot3(ax, NaN, NaN, NaN, '-',  'Color', cV, 'LineWidth', 1.4, 'HandleVisibility','off');
    trE = plot3(ax, NaN, NaN, NaN, '--', 'Color', cE, 'LineWidth', 1.0, 'HandleVisibility','off');
    hGps = plot3(ax, NaN, NaN, NaN, '.', 'Color', cG, 'MarkerSize', 14);

    hV = plot3(ax, NaN,NaN,NaN, 's', 'MarkerFaceColor', cV, 'MarkerEdgeColor', cV, 'MarkerSize', 10);
    hE = plot3(ax, NaN,NaN,NaN, 's', 'MarkerFaceColor', cE, 'MarkerEdgeColor', cE, 'MarkerSize', 10);
    legend(ax, [hV hE hGps hO hR hI hD], {'verdadero (planta)', 'estimado (EKF)', 'fijos GPS', ...
           'obstáculo', 'línea central', 'conos izq', 'conos der'}, 'Location','northeastoutside', 'AutoUpdate','off');

    %% Gráficas en vivo
    tEnd = hist.t(end);
    ax2 = axes('Parent', fig, 'Position', [0.07 0.06 0.4 0.22]); hold(ax2,'on'); grid(ax2,'on');
    eV = plot(ax2, NaN, NaN, 'Color', cE, 'LineWidth', 1.3);
    xlim(ax2, [0 tEnd]);  ylim(ax2, [0 1.15*max([err 0.1])]);
    xlabel(ax2, 't [s]');  ylabel(ax2, '|error| [m]');  title(ax2, 'Error de posición del EKF');

    ax3 = axes('Parent', fig, 'Position', [0.57 0.06 0.36 0.22]); hold(ax3,'on'); grid(ax3,'on');
    yyaxis(ax3,'left');  dV = plot(ax3, NaN, NaN, 'b-', 'LineWidth', 1.3);  ylabel(ax3, 'd_{obs} [m]');
    ylim(ax3, [0 1.1*max(hist.d_obs)]);
    yyaxis(ax3,'right'); vV = plot(ax3, NaN, NaN, 'r-', 'LineWidth', 1.1);  ylabel(ax3, 'v_x [m/s]');
    ylim(ax3, [0 1.2*max([hist.vx 0.1])]);
    if ~isempty(k_aeb), xline(ax3, hist.t(k_aeb), 'k--', 'AEB'); end
    xlim(ax3, [0 tEnd]);  xlabel(ax3, 't [s]');  title(ax3, 'Distancia al obstáculo y velocidad');

    %% Bucle
    n = numel(hist.t);
    idx = unique([1:op.paso:n, n]);
    dt = hist.t(2) - hist.t(1);
    while true
    for k = idx
        if ~isvalid(fig), return; end
        set(tfV, 'Matrix', makehgtform('translate', [hist.X(k)  hist.Y(k)  0], 'zrotate', hist.psi(k)));
        set(tfE, 'Matrix', makehgtform('translate', [hist.Xh(k) hist.Yh(k) 0], 'zrotate', hist.psih(k)));
        set(trV, 'XData', hist.X(1:k),  'YData', hist.Y(1:k),  'ZData', 0.03*ones(1,k));
        set(trE, 'XData', hist.Xh(1:k), 'YData', hist.Yh(1:k), 'ZData', 0.04*ones(1,k));
        g = kG(kG <= k);  g = g(max(1, end-op.nGps+1):end);
        set(hGps, 'XData', hist.gps_X(g), 'YData', hist.gps_Y(g), 'ZData', 0.1*ones(size(g)));
        if hist.stop(k), set(luzV, 'FaceColor', [1 0 0]); else, set(luzV, 'FaceColor', [0.35 0 0]); end
        set(eV, 'XData', hist.t(1:k), 'YData', err(1:k));
        set(dV, 'XData', hist.t(1:k), 'YData', hist.d_obs(1:k));
        set(vV, 'XData', hist.t(1:k), 'YData', hist.vx(1:k));
        if op.seguir
            X = hist.X(k); Y = hist.Y(k); psi = hist.psi(k);
            camtarget(ax, [X Y 0.3]);
            campos(ax, [X - 14*cos(psi), Y - 14*sin(psi), 7]);
            camva(ax, 50);
        end
        if hist.stop(k), est = '  AEB ACTIVO'; else, est = ''; end
        title(ax, sprintf('t = %.1f s   v = %.1f m/s   d_{obs} = %.1f m   err EKF = %.2f m%s', ...
              hist.t(k), hist.vx(k), hist.d_obs(k), err(k), est));
        drawnow;
        if ~isempty(vid)
            writeVideo(vid, getframe(fig));
        elseif ~isempty(op.gif)
            exportgraphics(fig, op.gif, 'Append', k ~= idx(1));
        else
            pause(op.paso*dt);
        end
    end
    if ~isempty(vid)
        close(vid);  fprintf('Vídeo guardado: %s\n', op.video);
        if isvalid(fig), close(fig); end
        return
    end
    if ~isempty(op.gif) || ~isvalid(fig), return; end
    pause(1);
    end
end

function [tf, luz] = crearCoche(ax, p, color, alfa)
% Caja del coche (solo visual) con luz de freno trasera.
    ancho = 1.4; alto = 0.5;
    xs = [-(p.lt + 0.3), p.ld + 0.3];  ys = [-ancho/2, ancho/2];  zs = [0, alto];
    [Xc, Yc, Zc] = ndgrid(xs, ys, zs);
    F = [1 2 4 3; 5 6 8 7; 1 2 6 5; 3 4 8 7; 1 3 7 5; 2 4 8 6];
    tf = hgtransform('Parent', ax);
    patch('Vertices', [Xc(:) Yc(:) Zc(:)], 'Faces', F, 'FaceColor', color, 'FaceAlpha', alfa, ...
          'EdgeColor', color*0.6, 'Parent', tf);
    line([p.ld+0.3, p.ld+1.0], [0 0], [alto alto], 'Color','k', 'LineWidth', 3, 'Parent', tf);
    xb = -(p.lt + 0.31);
    luz = patch('XData', xb*[1 1 1 1], 'YData', [-0.5 0.5 0.5 -0.5], 'ZData', [0.15 0.15 0.4 0.4], ...
                'FaceColor', [0.35 0 0], 'EdgeColor', 'none', 'Parent', tf);
    if alfa < 0.5, set(luz, 'Visible', 'off'); end
end
