function M = acrobot_M(q2, P)
c2 = cos(q2);
M11 = P.I1 + P.I2 + P.m1*P.lc1^2 + P.m2*(P.l1^2 + P.lc2^2 + P.l1*P.l2*c2);
M12 = P.I2 + P.m2*(P.lc2^2 + P.l1*P.lc2*c2);
M22 = P.I2 + P.m2*P.lc2^2;
M = [M11 M12; M12 M22];
end
