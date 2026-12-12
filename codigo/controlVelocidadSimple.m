function [Fx, e_int] = controlVelocidadSimple(v_ref, vx, e_int, dt, ctrl, p)
%CONTROLVELOCIDADSIMPLE  PI de velocidad con saturación y anti-windup.
    e  = v_ref - vx;
    Fx = ctrl.Kp*e + ctrl.Ki*e_int;

    % Anti-windup: solo se integra el error si el actuador no está saturado
    if Fx > -p.Fx_brake_max && Fx < p.Fx_drive_max
        e_int = e_int + e*dt;
    end

    Fx = min(max(Fx, -p.Fx_brake_max), p.Fx_drive_max);
end
