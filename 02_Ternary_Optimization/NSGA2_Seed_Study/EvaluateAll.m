function popOut = EvaluateAll(cand, tagname, empty_individual, TE, TD, BASE, WORK)
% Evaluate a list of designs. NWORK Abaqus jobs run at the same time (xargs -P), no MATLAB parallel toolbox needed.
    n = numel(cand);
    S = zeros(n,1); L = zeros(n,1); fr = zeros(n,1);
    M = str2double(getenv('NWORK'));  if isnan(M) || M < 1, M = 1; end
    names = arrayfun(@(i) sprintf('%s_%03d', tagname, i), 1:n, 'UniformOutput', false);
    if strcmp(getenv('DRYRUN'),'1')
        for i = 1:n, [S(i), L(i), fr(i)] = EvalDesign(cand{i}, names{i}, BASE, WORK); end
    else
        % 1) write all input files (fast, serial)
        for i = 1:n, WriteInp(cand{i}, names{i}, BASE, WORK); end
        % 2) run Abaqus + extraction, M jobs at a time
        lst = fullfile(WORK, [tagname '_list.txt']);
        f = fopen(lst,'w'); fprintf(f,'%s\n',names{:}); fclose(f);
        cmd = sprintf('cat "%s" | xargs -P %d -I{} bash "%s" {} "%s" "%s"', lst, M, fullfile(BASE,'run_one.sh'), WORK, BASE);
        system(cmd);
        % 3) read results
        for i = 1:n
            txt = fullfile(WORK, names{i}, [names{i} '.txt']);
            if ~exist(txt,'file'), error('No result for %s (see %s)', names{i}, fullfile(WORK,names{i},'abq_2.log')); end
            d = dlmread(txt, '\t', 1, 0);
            fr(i) = d(end,1); S(i) = d(end,2); L(i) = d(end,3);
            if ~strcmp(getenv('KEEPFILES'),'1'), rmdir(fullfile(WORK,names{i}),'s'); end
        end
    end
    popOut = repmat(empty_individual, n, 1);
    for i = 1:n
        popOut(i).Position = cand{i};
        popOut(i).Loss     = L(i);
        popOut(i).Storage  = S(i)/1e6;              % MPa
        popOut(i).freq     = fr(i);
        popOut(i).Delta    = L(i)/S(i);
        popOut(i).Cost     = [abs(L(i)/S(i)-TD)/TD, abs(S(i)/1e6-TE)/TE];   % [tan delta, Storage]
    end
end
