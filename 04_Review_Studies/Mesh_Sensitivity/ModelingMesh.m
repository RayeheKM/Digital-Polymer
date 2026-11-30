function ModelingMesh(baseInp, outInp, binaryStr, modelingtype)
% ModelingMesh
% Mesh-independent adaptation of the user's original Modeling.m.
% Reads a mesh template and inserts the 36 pixel material-section assignments.
%
% binaryStr order is Set-1 ... Set-36, exactly as in the original code.
% Pair mapping:
%   ST: 0 Soft, 1 Stiff
%   SV: 0 Soft, 1 Visco
%   VT: 0 Visco, 1 Stiff

    if numel(binaryStr) ~= 36
        error('binaryStr must contain exactly 36 binary digits.');
    end
    if ~any(strcmp(modelingtype, {'ST','SV','VT'}))
        error('modelingtype must be ST, SV, or VT.');
    end

    lines = readlines(baseInp);
    marker = "** INSERT_PIXEL_SECTIONS_HERE";
    idx = find(strtrim(lines) == marker, 1);
    if isempty(idx)
        error('Insertion marker not found in mesh template: %s', baseInp);
    end

    sectionLines = strings(0,1);
    for i = 1:36
        bit = binaryStr(i);
        switch modelingtype
            case 'ST'
                if bit == '0', mat = 'Soft'; else, mat = 'Stiff'; end
            case 'SV'
                if bit == '0', mat = 'Soft'; else, mat = 'Visco'; end
            case 'VT'
                if bit == '0', mat = 'Visco'; else, mat = 'Stiff'; end
        end
        sectionLines(end+1,1) = "** Section: " + mat; %#ok<AGROW>
        sectionLines(end+1,1) = "*Solid Section, elset=Set-" + i + ", material=" + mat; %#ok<AGROW>
        sectionLines(end+1,1) = ","; %#ok<AGROW>
    end

    outLines = [lines(1:idx-1); sectionLines; lines(idx+1:end)];
    writelines(outLines, outInp);
end
