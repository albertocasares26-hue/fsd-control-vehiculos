%% test_elipseAdherencia  —  comprobaciones de la elipse de adherencia
% Ejecutar con la carpeta que contiene elipseAdherencia.m como carpeta actual.

clear; clc;

% Parámetros del vehículo (los mismos que en las prácticas)
p = struct();
p.m = 230;  p.g = 9.81;
p.ld = 0.765;  p.lt = 0.765;
p.mu_t = 1.5;  p.mu_d = 0.95*p.mu_t;
p.Fx_drive_max = 2500;  p.Fx_brake_max = 5000;

[~, lim] = elipseAdherencia(0, p);
tol = 1e-9;

%% 1) Lateral nulo -> todo el agarre disponible en longitudinal
assert(abs(elipseAdherencia(0, p, 'traccion') - lim.ax_lim_acc)  < tol);
assert(abs(elipseAdherencia(0, p, 'frenada')  - lim.ax_lim_fren) < tol);

%% 2) Lateral al límite -> nada disponible en longitudinal
assert(abs(elipseAdherencia(lim.ay_lim, p, 'traccion')) < tol);
assert(abs(elipseAdherencia(lim.ay_lim, p, 'frenada'))  < tol);

%% 3) Punto conocido: ay = (sqrt(3)/2)*ay_lim  ->  ax = 0.5*ax_lim
ax = elipseAdherencia(sqrt(3)/2*lim.ay_lim, p, 'frenada');
assert(abs(ax - 0.5*lim.ax_lim_fren) < 1e-9);

%% 4) Simetría en el signo de ay y monotonía decreciente
ay = linspace(0, lim.ay_lim, 50);
ax = elipseAdherencia(ay, p);
assert(all(diff(ax) <= 0));
assert(all(abs(elipseAdherencia(-ay, p) - ax) < tol));

%% 5) Pasarse del límite lateral no da números complejos
[ax, l2] = elipseAdherencia(1.2*lim.ay_lim, p);
assert(isreal(ax) && ax == 0 && l2.ay_excedido);

%% 6) Tipos de tracción: solo cuentan los ejes motrices
Fzt = p.m*p.g*p.ld/(p.ld+p.lt);
Fzd = p.m*p.g*p.lt/(p.ld+p.lt);
pT = p;  pT.traccion = 'trasera';
assert(abs(elipseAdherencia(0, pT) - p.mu_t*Fzt/p.m) < tol);
pD = p;  pD.traccion = 'delantera';
assert(abs(elipseAdherencia(0, pD) - p.mu_d*Fzd/p.m) < tol);
pA = p;  pA.traccion = 'total';
assert(abs(elipseAdherencia(0, pA) - lim.ax_lim_acc) < tol);
% la frenada NO depende de la tracción
assert(abs(elipseAdherencia(0, pT, 'frenada') - lim.ax_lim_fren) < tol);
assert(abs(elipseAdherencia(0, pD, 'frenada') - lim.ax_lim_fren) < tol);
% un texto no válido debe dar error (no pasar en silencio como 'total')
pX = p;  pX.traccion = 'trasero';
try
    elipseAdherencia(0, pX);  error('debía fallar');
catch ME
    assert(strcmp(ME.identifier, 'elipseAdherencia:traccion'));
end

%% 7) Coherencia con pasoDinamico: mismo presupuesto de fuerza
Fzd = p.m*p.g*p.lt/(p.ld+p.lt);
Fx_max_pasoDinamico = p.mu_d*Fzd + p.mu_t*Fzt;      % línea "Fx_max" de P2-P5
assert(abs(lim.ax_lim_fren*p.m - Fx_max_pasoDinamico) < 1e-6);

disp('Todas las comprobaciones han pasado.');

%% Ejemplo: skidpad de P2 (R = 9.125 m) y curva con 1/3 de agarre lateral
R = 9.125;
fprintf('\nLímites: ay_lim = %.2f m/s^2 (%.2f g)\n', lim.ay_lim, lim.ay_lim/p.g);
fprintf('Skidpad (lateral puro): v_max = sqrt(ay_lim*R) = %.1f m/s = %.0f km/h\n', ...
        sqrt(lim.ay_lim*R), 3.6*sqrt(lim.ay_lim*R));
ay_ej = lim.ay_lim/3;
fprintf('Con ay = ay_lim/3 queda %.2f m/s^2 de aceleración y %.2f m/s^2 de frenada.\n', ...
        elipseAdherencia(ay_ej, p, 'traccion'), elipseAdherencia(ay_ej, p, 'frenada'));

%% Diagrama g-g
ay = linspace(-lim.ay_lim, lim.ay_lim, 400);
figure('Name','Elipse de adherencia','Color','w'); hold on; grid on; axis equal;
plot(ay/p.g,  elipseAdherencia(ay, p, 'traccion')/p.g, 'b', 'LineWidth', 1.5);
plot(ay/p.g, -elipseAdherencia(ay, p, 'frenada')/p.g,  'r', 'LineWidth', 1.5);
yline(p.Fx_drive_max/p.m/p.g, 'k--');   % límite del motor, aparte de la adherencia
xlabel('a_y [g]'); ylabel('a_x [g]');
legend('tracción (adherencia)','frenada','límite motor','Location','best');
title('Elipse de adherencia combinada (diagrama g-g)');