function H = acrobot_energy(X, P)
N = size(X, 1);
H = zeros(N, 1);
for k = 1:N
    q1 = X(k,1); q2 = X(k,2); dq = X(k,3:4).';
    KE = 0.5 * dq.' * acrobot_M(q2, P) * dq;
    U  = -P.a*cos(q1) - P.b*cos(q1+q2);
    H(k) = KE + U;
end
end
