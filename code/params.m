function P = params()

P.m1 = 1;      P.m2 = 1;
P.l1 = 1;      P.l2 = 2;
P.I1 = 0.083;  P.I2 = 0.33;
P.g  = 9.81;
P.tau_max = 20;

P.lc1 = P.l1/2;
P.lc2 = P.l2/2;

P.a = (P.m1*P.lc1 + P.m2*P.l1)*P.g;
P.b = P.m2*P.lc2*P.g;

P.eq      = [0 0; 0 pi; pi 0; pi pi];
P.eqName  = {'(0,0)', '(0,pi)', '(pi,0)', '(pi,pi)'};
P.eqTitle = {'(0,0)', '(0,\pi)', '(\pi,0)', '(\pi,\pi)'};
end
