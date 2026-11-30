%% Mesh convergence using the user's Modeling -> Abaqus -> ConfigRun workflow
% Creates 3 mesh templates, then 9 material-assigned input decks:
%   ST/SV/VT x Coarse/Current/Fine, all using the same 6x6 checkerboard.
%
% Pipeline:
%   1) Generate mesh template .inp files from geometry in SampleConfig03.inp
%   2) Call ModelingMesh.m (generalized version of the user's Modeling.m)
%   3) Run Abaqus on each assigned .inp
%   4) Call ConfigRun_VolumeIntegration.py (adapted from user's ConfigRun.py)
%   5) Read the same Frequency/Storage/Loss TSV format used in original scripts
%   6) Save .mat results and plot ST, SV, VT separately with original colors

clc; close all;

%% USER SETTINGS
WORK_DIR = fileparts(mfilename('fullpath'));
BASE_INP = fullfile(WORK_DIR, 'SampleConfig03.inp');
ABAQUS_CMD = 'abaqus';
N_CPUS = 4;
TARGET_FREQUENCY = 1.0;
RUN_ABAQUS = true;

MODELING_FUNCTION = fullfile(WORK_DIR, 'ModelingMesh.m');
CONFIG_RUN = fullfile(WORK_DIR, 'ConfigRun_VolumeIntegration.py');

% Elements per pixel: [nx, ny, nz]
meshDefs = struct( ...
    'name', {'Coarse','Current','Fine'}, ...
    'nxPix', {12,24,36}, ...
    'nyPix', {12,24,36}, ...
    'nz', {1,2,3});

pairs = {'ST','SV','VT'};

% Geometry from SampleConfig03.inp: 18 x 18 x 0.3 mm.
xMin = 0.0; xMax = 0.018;
yMin = -0.006; yMax = 0.012;
zMin = 0.0; zMax = 0.0003;
nPixel = 6;

% Exact colors from NewPlotResults.m
colors.ST.face = [0.60, 0.475, 0.60];
colors.ST.edge = [0.420, 0.3325, 0.420];
colors.SV.face = [0.825, 0.575, 0.40];
colors.SV.edge = [0.5775, 0.4025, 0.280];
colors.VT.face = [0.625, 0.650, 0.60];
colors.VT.edge = [0.4375, 0.455, 0.420];

if ~isfile(BASE_INP), error('Missing SampleConfig03.inp in %s', WORK_DIR); end
if ~isfile(MODELING_FUNCTION), error('Missing ModelingMesh.m'); end
if ~isfile(CONFIG_RUN), error('Missing ConfigRun_VolumeIntegration.py'); end
addpath(WORK_DIR);

oldDir = pwd;
cleanupObj = onCleanup(@() cd(oldDir));
cd(WORK_DIR);

%% Read the three material definitions from the user's original inp.
sourceLines = readlines(BASE_INP);
iMat = find(startsWith(strtrim(sourceLines), '*Material, name=Soft', 'IgnoreCase', true), 1);
iStep = find(startsWith(strtrim(sourceLines), '*Step, name=Step-1', 'IgnoreCase', true), 1);
if isempty(iMat) || isempty(iStep) || iStep <= iMat
    error('Could not locate material definitions and Step-1 in SampleConfig03.inp.');
end
materialLines = sourceLines(iMat:iStep-1);

%% One checkerboard, same bit ordering as Set-1 ... Set-36 in Modeling.m
checker = mod((0:5)' + (0:5), 2);
binaryVector = reshape(checker.', 1, []);
binaryStr = char('0' + binaryVector);

fprintf('Checkerboard (0/1), top row first:\n');
disp(checker);

%% Generate the 3 mesh templates, then call ModelingMesh for each pair.
summary = table();

for im = 1:numel(meshDefs)
    md = meshDefs(im);
    nx = 6 * md.nxPix;
    ny = 6 * md.nyPix;
    nz = md.nz;

    templateName = sprintf('MeshTemplate_%s.inp', md.name);
    templatePath = fullfile(WORK_DIR, templateName);

    writeMeshTemplate(templatePath, materialLines, nx, ny, nz, ...
        xMin, xMax, yMin, yMax, zMin, zMax, TARGET_FREQUENCY);

    fprintf('\nCreated %s: %d x %d x %d elements = %d total\n', ...
        templateName, nx, ny, nz, nx*ny*nz);

    for ip = 1:numel(pairs)
        pair = pairs{ip};
        jobName = sprintf('%s_%s_Checkerboard', pair, md.name);
        inpPath = fullfile(WORK_DIR, [jobName '.inp']);
        odbPath = fullfile(WORK_DIR, [jobName '.odb']);
        txtPath = fullfile(WORK_DIR, [jobName '.txt']);

        % This is the user's Modeling.m section-assignment operation,
        % generalized to accept a mesh template rather than fixed line numbers.
        ModelingMesh(templatePath, inpPath, binaryStr, pair);

        if RUN_ABAQUS
            if isfile(odbPath), delete(odbPath); end
            if isfile(txtPath), delete(txtPath); end

            % Run from WORK_DIR and pass only the INP filename to Abaqus.
            % Abaqus rejects whitespace inside the value of input=, even when
            % an absolute path is surrounded by quotes. WORK_DIR may contain
            % spaces; that is fine because it is the process working directory.
            cmdAbaqus = sprintf('%s job=%s input=%s.inp cpus=%d interactive', ...
                ABAQUS_CMD, jobName, jobName, N_CPUS);
            fprintf('Running %s\n', jobName);
            [statusA, outA] = system(cmdAbaqus);
            if statusA ~= 0 || ~isfile(odbPath)
                fprintf(2, '%s\n', outA);
                error('Abaqus failed for %s; inspect .msg/.dat/.sta.', jobName);
            end

            % Call the user's ConfigRun workflow with explicit ODB/output paths.
            % All three files are in WORK_DIR, so use basenames here too.
            % This avoids passing any whitespace-containing paths through the
            % Abaqus command-line parser.
            cmdExtract = sprintf('%s python %s %s.odb %s.txt %.12g', ...
                ABAQUS_CMD, 'ConfigRun_VolumeIntegration.py', ...
                jobName, jobName, TARGET_FREQUENCY);
            [statusP, outP] = system(cmdExtract);
            if statusP ~= 0 || ~isfile(txtPath)
                fprintf(2, '%s\n', outP);
                error('ConfigRun homogenization failed for %s.', jobName);
            end
        end

        if ~isfile(txtPath)
            error('Missing homogenized output text file: %s', txtPath);
        end

        D = readmatrix(txtPath, 'FileType','text', 'Delimiter','\t', 'NumHeaderLines',1);
        if isempty(D)
            error('No numerical result in %s', txtPath);
        end
        [~, idxFreq] = min(abs(D(:,1)-TARGET_FREQUENCY));
        freq = D(idxFreq,1);
        Storage = D(idxFreq,2);
        Loss = D(idxFreq,3);
        TanDelta = Loss / abs(Storage);

        % Keep the original .mat variable names used by NewPlotResults.m.
        configMatrix = reshape(binaryStr, 6, 6);
        config = bin2dec(binaryStr);
        save(fullfile(WORK_DIR, [jobName '.mat']), ...
            'configMatrix','config','Loss','Storage','freq');

        row = table(string(pair), string(md.name), nx*ny*nz, ...
            md.nxPix, md.nyPix, md.nz, freq, Storage/1e6, ...
            Loss/1e6, TanDelta, ...
            'VariableNames', {'Pair','Mesh','TotalElements', ...
            'ElementsPerPixelX','ElementsPerPixelY','ElementsThroughThickness', ...
            'Frequency_Hz','Eprime_MPa','Epp_MPa','TanDelta'});
        summary = [summary; row]; %#ok<AGROW>
    end
end

writetable(summary, fullfile(WORK_DIR,'MeshStudy_Summary.csv'));
disp(summary);

%% Separate convergence plots, using NewPlotResults.m RGB values.
meshOrder = {'Coarse','Current','Fine'};
for ip = 1:numel(pairs)
    pair = pairs{ip};
    T = summary(strcmp(summary.Pair,pair),:);
    ord = zeros(height(T),1);
    for q = 1:3
        ord(strcmp(T.Mesh,meshOrder{q})) = q;
    end
    [~,ix] = sort(ord);
    T = T(ix,:);

    C = colors.(pair);
    fig = figure('Color','w','Units','inches','Position',[1 1 4 3.5]);
    ax = axes('Parent',fig,'Position',[0.15 0.15 0.68 0.76]);
    hold(ax,'on'); box(ax,'on');
    set(ax,'FontName','Times New Roman','FontSize',12, ...
        'YScale','log','XScale','linear','LineWidth',0.8);

    plot(ax,T.TanDelta,T.Eprime_MPa,'-o', ...
        'Color',C.edge,'MarkerFaceColor',C.face, ...
        'MarkerEdgeColor',C.edge,'MarkerSize',6,'LineWidth',1.2);

    for q = 1:height(T)
        text(ax,T.TanDelta(q),T.Eprime_MPa(q)*1.04,char(T.Mesh(q)), ...
            'FontName','Times New Roman','FontSize',9, ...
            'HorizontalAlignment','center','VerticalAlignment','bottom');
    end

    xlabel(ax,'tan \delta');
    ylabel(ax,'E'' (MPa)');
    title(ax,[pair ' mesh convergence'],'FontWeight','normal');

    inset = axes('Parent',fig,'Position',[0.77 0.72 0.17 0.19]);
    imagesc(inset,checker);
    colormap(inset,[C.face; min(1,C.face*1.3)]);
    axis(inset,'image'); axis(inset,'off');
    set(inset,'YDir','reverse');
    title(inset,'6 x 6','FontName','Times New Roman', ...
        'FontSize',8,'FontWeight','normal');

    out = fullfile(WORK_DIR,['MeshConvergence_' pair '_UsingConfigRun']);
    print(fig,[out '.png'],'-dpng','-r600');
    print(fig,[out '.pdf'],'-dpdf','-painters');
    savefig(fig,[out '.fig']);
end

fprintf('\nCompleted: 9 inp decks, 9 Abaqus jobs, 9 ConfigRun outputs.\n');

%% ------------------------------------------------------------------------
function writeMeshTemplate(outFile, materialLines, nx, ny, nz, ...
    xMin, xMax, yMin, yMax, zMin, zMax, targetFreq)

    npx = nx/6;
    npy = ny/6;
    if mod(nx,6) || mod(ny,6)
        error('nx and ny must be divisible by six.');
    end

    fid = fopen(outFile,'w');
    if fid < 0, error('Cannot create %s',outFile); end
    c = onCleanup(@() fclose(fid));

    fprintf(fid,'*Heading\n** Mesh template generated for convergence study\n');
    fprintf(fid,'*Preprint, echo=NO, model=NO, history=NO, contact=NO\n');
    fprintf(fid,'*Part, name=Part-1\n*Node\n');

    for k=0:nz
        z=zMin+(zMax-zMin)*k/nz;
        for j=0:ny
            y=yMin+(yMax-yMin)*j/ny;
            for i=0:nx
                x=xMin+(xMax-xMin)*i/nx;
                nid=nodeID(i,j,k,nx,ny);
                fprintf(fid,'%d, %.12g, %.12g, %.12g\n',nid,x,y,z);
            end
        end
    end

    fprintf(fid,'*Element, type=C3D8R\n');
    elem=0;
    sets=cell(36,1);
    nPer=npx*npy*nz;
    for s=1:36, sets{s}=zeros(nPer,1); end
    counts=zeros(36,1);

    for k=0:nz-1
        for j=0:ny-1
            rowTop=6-floor(j/npy);
            for i=0:nx-1
                col=floor(i/npx)+1;
                setID=(rowTop-1)*6+col;

                n1=nodeID(i,j,k,nx,ny);
                n2=nodeID(i+1,j,k,nx,ny);
                n3=nodeID(i+1,j+1,k,nx,ny);
                n4=nodeID(i,j+1,k,nx,ny);
                n5=nodeID(i,j,k+1,nx,ny);
                n6=nodeID(i+1,j,k+1,nx,ny);
                n7=nodeID(i+1,j+1,k+1,nx,ny);
                n8=nodeID(i,j+1,k+1,nx,ny);

                elem=elem+1;
                fprintf(fid,'%d, %d, %d, %d, %d, %d, %d, %d, %d\n', ...
                    elem,n1,n2,n3,n4,n5,n6,n7,n8);
                counts(setID)=counts(setID)+1;
                sets{setID}(counts(setID))=elem;
            end
        end
    end

    for s=1:36
        fprintf(fid,'*Elset, elset=Set-%d\n',s);
        writeIDs(fid,sets{s});
    end
    fprintf(fid,'** INSERT_PIXEL_SECTIONS_HERE\n');
    fprintf(fid,'*End Part\n');

    fprintf(fid,'*Assembly, name=Assembly\n');
    fprintf(fid,'*Instance, name=Part-1-1, part=Part-1\n*End Instance\n');

    left=zeros((ny+1)*(nz+1),1);
    right=zeros((ny+1)*(nz+1),1);
    q=0;
    for k=0:nz
        for j=0:ny
            q=q+1;
            left(q)=nodeID(0,j,k,nx,ny);
            right(q)=nodeID(nx,j,k,nx,ny);
        end
    end

    fprintf(fid,'*Nset, nset=Set-23, instance=Part-1-1\n');
    writeIDs(fid,left);
    fprintf(fid,'*Nset, nset=Set-24, instance=Part-1-1\n');
    fprintf(fid,'%d\n',nodeID(0,0,0,nx,ny));
    fprintf(fid,'*Nset, nset=Set-25, instance=Part-1-1\n');
    writeIDs(fid,right);
    fprintf(fid,'*End Assembly\n');

    for i=1:numel(materialLines)
        fprintf(fid,'%s\n',materialLines(i));
    end

    fprintf(fid,'*Step, name=Step-1, nlgeom=NO, perturbation\n');
    fprintf(fid,'*Steady State Dynamics, direct, friction damping=NO\n');
    fprintf(fid,'0.99, %.12g, 3,\n',targetFreq);
    fprintf(fid,'*Boundary, real\n');
    fprintf(fid,'Set-23, 1, 1\n');
    fprintf(fid,'Set-24, 2, 2\n');
    fprintf(fid,'Set-24, 3, 3\n');
    fprintf(fid,'Set-25, 1, 1, 0.0002\n');
    fprintf(fid,'*Output, field\n');
    fprintf(fid,'*Element Output, directions=YES\n');
    fprintf(fid,'S, E\n');
    fprintf(fid,'*End Step\n');
end

function nid=nodeID(i,j,k,nx,ny)
    nid=i+(nx+1)*(j+(ny+1)*k)+1;
end

function writeIDs(fid,ids)
    ids=ids(:);
    for i=1:16:numel(ids)
        last=min(i+15,numel(ids));
        fprintf(fid,'%d, ',ids(i:last-1));
        fprintf(fid,'%d\n',ids(last));
    end
end
