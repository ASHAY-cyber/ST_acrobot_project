function [A, B, Mstar, Kstar] = linearize_eq(q1s, q2s, P)

Mstar = acrobot_M(q2s, P);

c1  = cos(q1s);
c12 = cos(q1s + q2s);
Kstar = -[P.a*c1 + P.b*c12,  P.b*c12;
          P.b*c12,           P.b*c12];

A = [zeros(2), eye(2);
     Mstar \ Kstar, zeros(2)];
B = [0; 0; Mstar \ [0; 1]];
end
