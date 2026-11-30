function [A, B, G1, G2] = linearize_eq(q1s, q2s, P)
M = acrobot_M(q2s, P);

c1 = cos(q1s);
c12 = cos(q1s + q2s);
K = -[P.a*c1 + P.b*c12, P.b*c12;
      P.b*c12, P.b*c12];

A = [zeros(2) eye(2); M\K zeros(2)];
B = [0; 0; M\[0; 1]];

G1 = clean_tf(tf(ss(A, B, [1 0 0 0], 0)));
G2 = clean_tf(tf(ss(A, B, [0 1 0 0], 0)));
end

function G = clean_tf(G)
[n, d] = tfdata(G, 'v');
n(abs(n) < 1e-9) = 0;
d(abs(d) < 1e-9) = 0;
G = tf(n, d);
end
