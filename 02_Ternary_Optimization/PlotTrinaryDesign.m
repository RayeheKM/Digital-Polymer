
% design = [2	1	1	1	2	1	0	1	1	2	2	1	1	1	1	0	1	0	1	1	1	2	2	2	0	0	1	1	0	2	1	0 0	0	1	2]; %200MPa08tandelta
% design = [2	1	0	2	2	1	0	0	0	0	0	0	1	2	0	0	2	0	1	0	2	0	1	2	1	0	0	0	1	0	0	0	2	2	2	2]; %100MPa02tandelta
design = [0	0	2	0	0	1	0	2	1	0	1	0	2	1	0	2	1	0	1	0	1	1	1	2	2	0	1	2	2	1	2	2	2	2	0	1];  % 250MPa04tandelta
% design = [2	0	2	0	2	0	2	2	2	2	2	2	2	2	1	2	0	0	0	0	2	2	2	2	2	2	2	2	0	2	1	1	0	0	0	2]; % 1000MPa01tandelta


modelingtype = 'SVT';
% -------- Colors (same as your codes) --------
softColor  = [0.80, 0.40, 0.40];  % Muted Red
stiffColor = [0.40, 0.55, 0.80];  % Muted Blue
viscoColor = [0.85, 0.75, 0.40];  % Muted Yellow

% -------- Map 0/1/2 → colors depending on modelingtype --------
switch modelingtype
    case 'ST'   % binary: 0 -> soft, 1 -> stiff
        color0 = softColor;
        color1 = stiffColor;
        color2 = stiffColor;  % unused, but define anyway

    case 'VT'   % binary: 0 -> visco, 1 -> stiff
        color0 = viscoColor;
        color1 = stiffColor;
        color2 = stiffColor;

    case 'SV'   % binary: 0 -> soft, 1 -> visco
        color0 = softColor;
        color1 = viscoColor;
        color2 = viscoColor;

    case 'SVT'  % trinary: 0 -> soft, 1 -> visco, 2 -> stiff
        color0 = softColor;
        color1 = viscoColor;
        color2 = stiffColor;

    otherwise
        error('Unknown modelingtype: %s (use ST, VT, SV, or SVT)', modelingtype);
end

% -------- Make sure design is a square matrix --------
if isvector(design)
    N = numel(design);
    n = sqrt(N);
    if abs(n - round(n)) > 1e-10
        error('Design vector length must be a perfect square (e.g., 36 for 6x6).');
    end
    n = round(n);
    designMatrix = reshape(design, [n, n]);  % row-major
else
    designMatrix = design;
end

[nRows, nCols] = size(designMatrix);

% -------- Create figure in your style --------
fig = figure;
set(fig, 'Units', 'inches', 'Position', [1, 1, 1.5, 1.5]);
axis tight off;
set(gca, 'Position', [0 0 1 1]);  % fill entire figure

% -------- Plot each cell as a colored square with black edges --------
for row = 1:nRows
    for col = 1:nCols
        val = designMatrix(row, col);

        switch val
            case 0
                color = color0;
            case 1
                color = color1;
            case 2
                color = color2;
            otherwise
                error('Design contains value %d (only 0,1,2 allowed).', val);
        end

        rectangle('Position', [col-1, -row+nRows, 1, 1], ...
            'FaceColor', color, ...
            'EdgeColor', 'k');  % black grid lines
        hold on;
    end
end

set(gca, 'XTick', [], 'YTick', []);
grid off;
