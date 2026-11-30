function y=Mutate(x,mu)

    % x: input vector of 0s, 1s, and 2s
    % mu: mutation rate (fraction of elements to mutate)

    nVar = numel(x);              % Number of variables
    nMu = ceil(mu * nVar);       % Number to mutate

    j = randsample(nVar, nMu);   % Indices to mutate

    y = x;                       % Copy original
    new_vals = randi([0 2], size(j));  % New random values (0,1,2)
    y(j) = new_vals;             % Substitute mutated values

end