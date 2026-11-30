function inp = WriteInp(pos, jobname, BASE, WORK)
% Write the .inp of one ternary design (0 Soft, 1 Visco, 2 Stiff) into WORK/<jobname>/.
% Same model as your Modeling_SVT.m (SampleConfig03.inp, 114596 lines + 36 sections + rest).
    wd = fullfile(WORK, jobname);
    if ~exist(wd,'dir'), mkdir(wd); end
    names = {'Soft','Visco','Stiff'};
    fin  = fopen(fullfile(BASE,'SampleConfig03.inp'),'r');
    inp  = fullfile(wd,[jobname '.inp']);
    fout = fopen(inp,'w');
    for i = 1:114596
        fprintf(fout,'%s\n',fgetl(fin));
    end
    for i = 1:36
        m = names{pos(i)+1};
        fprintf(fout,'** Section: %s\n',m);
        fprintf(fout,'*Solid Section, elset=Set-%d, material=%s\n',i,m);
        fprintf(fout,',\n');
    end
    while ~feof(fin)
        fprintf(fout,'%s\n',fgetl(fin));
    end
    fclose(fin); fclose(fout);
end
