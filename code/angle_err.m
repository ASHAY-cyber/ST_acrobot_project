function e = angle_err(X, xs)
e = X - xs;
e(1:2, :) = mod(e(1:2, :) + pi, 2*pi) - pi;
end
