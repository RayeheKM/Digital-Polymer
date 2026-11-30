function y = Neighbor(x)
    % Neighbor - returns a random reordering of the input vector
    y = x(randperm(numel(x)));
end