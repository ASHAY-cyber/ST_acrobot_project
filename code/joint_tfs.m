function [G1, G2] = joint_tfs(A, B)
C1 = [1 0 0 0];
C2 = [0 1 0 0];
G1 = clean_tf(tf(ss(A, B, C1, 0)));
G2 = clean_tf(tf(ss(A, B, C2, 0)));
end

function G = clean_tf(G)
[n, d] = tfdata(G, 'v');
n(abs(n) < 1e-9) = 0;
d(abs(d) < 1e-9) = 0;
G = tf(n, d);
end
