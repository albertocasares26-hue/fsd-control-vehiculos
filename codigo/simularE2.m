function hist = simularE2(z0, p, ctrl, geom, dt, Tmax, modelo)
    N = round(Tmax/dt);  z = z0;  e_int = 0;
    L = p.ld + p.lt;
    delta = atan(L/geom.R); 
    % Control lateral: volante fijo por defecto; con ctrl.lateral = 'purepursuit'
    % (perfil activo) se sigue la línea central del círculo con controlLateral.
    usarPP = isfield(ctrl, 'lateral') && strcmpi(ctrl.lateral, 'purepursuit');
    if usarPP
        % Círculo central en el sentido de la marcha (sale de (0,-R) hacia +X: antihorario)
        th = (-pi/2 + (0:359)'*2*pi/360);
        circulo = geom.R*[cos(th), sin(th)];
        % Parámetros del Pure Pursuit de P4 si no vienen en p
        if ~isfield(p, 'Ld0'),       p.Ld0 = 2.0;       end
        if ~isfield(p, 'kLd'),       p.kLd = 0.3;       end
        if ~isfield(p, 'delta_max'), p.delta_max = 0.5; end
        mem_lat.idx = 1;
    end
    hist.t=zeros(1,N); hist.X=zeros(1,N); hist.Y=zeros(1,N); hist.psi=zeros(1,N);
    hist.vx=zeros(1,N); hist.vy=zeros(1,N); hist.r=zeros(1,N);
    hist.af=zeros(1,N); hist.ar=zeros(1,N);
    for k = 1:N
        [Fx, e_int] = controlVelocidadSimple(ctrl.v_skid, z(4), e_int, dt, ctrl, p);
        if usarPP
            est.X=z(1); est.Y=z(2); est.psi=z(3); est.vx=z(4);
            [delta, mem_lat] = controlLateral(est, circulo, p, mem_lat);
        end
        u = [Fx; delta];
        vx_c = max(z(4), 1.0);
        hist.af(k) = delta - (z(5) + p.ld*z(6))/vx_c;
        hist.ar(k) =       - (z(5) - p.lt*z(6))/vx_c;
        z = modelo(z, u, p, dt);
        hist.t(k)=(k-1)*dt; hist.X(k)=z(1); hist.Y(k)=z(2); hist.psi(k)=z(3);
        hist.vx(k)=z(4); hist.vy(k)=z(5); hist.r(k)=z(6);
    end
    th = unwrap(atan2(hist.Y, hist.X));
    nV = floor((th - th(1))/(2*pi));                  
    hist.tVueltas = zeros(1, max(0, max(nV)));        
    for n = 1:numel(hist.tVueltas)
        hist.tVueltas(n) = hist.t(find(nV >= n, 1));
    end
    rad = hypot(hist.X, hist.Y);
    hist.fueraCarril = any(rad < geom.R_in | rad > geom.R_out);
end