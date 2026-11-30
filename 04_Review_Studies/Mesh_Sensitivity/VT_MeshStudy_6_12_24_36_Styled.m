%% VT-only mesh sensitivity study for the user's attached 6x6 pattern
% Pair: VT (0 = Visco, 1 = Stiff), exactly matching ModelingMesh.m.
% Mesh levels: 6, 12, 24, and 36 elements per pixel in x/y;
% two C3D8R elements through thickness for every mesh.
%
% Pipeline: create INP -> ModelingMesh -> Abaqus -> ConfigRun volume integral
% -> extract E', E'', tan(delta) -> log-scale convergence plots.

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

% Mesh levels: elements per pixel in x/y; keep thickness discretization fixed.
elemPerPixel = [6 12 24 36];
nzLayers = 2;
pair = 'VT';
selectedMeshPerPixel = 24; % Original selected mesh: 24 x 24 x 2 per pixel

% Geometry from SampleConfig03.inp: 18 x 18 x 0.3 mm.
xMin = 0.0; xMax = 0.018;
yMin = -0.006; yMax = 0.012;
zMin = 0.0; zMax = 0.0003;

% Phase colors sampled from the manuscript's Fig. 8 legend:
% Soft = muted red, Visco = gold/yellow, Stiff = blue.
phaseColor.Soft  = [204 102 102]/255;
phaseColor.Visco = [217 190 102]/255;
phaseColor.Stiff = [102 139 204]/255;

% Exact binary pattern from the user's attached image, top row first.
% 0 = Visco (yellow), 1 = Stiff (blue), as defined for VT in ModelingMesh.m.
patternVT = [ ...
    0 0 0 0 0 0; ...
    1 0 0 0 1 0; ...
    0 0 1 0 0 1; ...
    0 0 0 1 1 0; ...
    1 1 1 1 1 1; ...
    0 0 0 0 0 0];

binaryVector = reshape(patternVT.', 1, []);
binaryStr = char('0' + binaryVector);

if ~isfile(BASE_INP), error('Missing SampleConfig03.inp in %s', WORK_DIR); end
if ~isfile(MODELING_FUNCTION), error('Missing ModelingMesh.m'); end
if ~isfile(CONFIG_RUN), error('Missing ConfigRun_VolumeIntegration.py'); end
addpath(WORK_DIR);

oldDir = pwd;
cleanupObj = onCleanup(@() cd(oldDir));
cd(WORK_DIR);

%% Read the original material definitions.
sourceLines = readlines(BASE_INP);
iMat = find(startsWith(strtrim(sourceLines), '*Material, name=Soft', 'IgnoreCase', true), 1);
iStep = find(startsWith(strtrim(sourceLines), '*Step, name=Step-1', 'IgnoreCase', true), 1);
if isempty(iMat) || isempty(iStep) || iStep <= iMat
    error('Could not locate material definitions and Step-1 in SampleConfig03.inp.');
end
materialLines = sourceLines(iMat:iStep-1);

fprintf('VT pattern (0=Visco/yellow, 1=Stiff/blue), top row first:\n');
disp(patternVT);

results = table();

%% Generate and run VT only, for each coarse mesh.
for im = 1:numel(elemPerPixel)
    npp = elemPerPixel(im);
    nx = 6*npp;
    ny = 6*npp;
    nz = nzLayers;
    totalElements = nx*ny*nz;
    meshName = sprintf('Coarse_%02dPerPixel', npp);
    templateName = sprintf('MeshTemplate_%s.inp', meshName);
    templatePath = fullfile(WORK_DIR, templateName);

    writeMeshTemplate(templatePath, materialLines, nx, ny, nz, ...
        xMin, xMax, yMin, yMax, zMin, zMax, TARGET_FREQUENCY);

    jobName = sprintf('VT_%s_AttachedPattern', meshName);
    inpPath = fullfile(WORK_DIR, [jobName '.inp']);
    odbPath = fullfile(WORK_DIR, [jobName '.odb']);
    txtPath = fullfile(WORK_DIR, [jobName '.txt']);

    ModelingMesh(templatePath, inpPath, binaryStr, 'VT');
    fprintf('\nCreated %s: %d x %d x %d elements = %d total\n', ...
        templateName, nx, ny, nz, totalElements);

    if RUN_ABAQUS
        if isfile(odbPath), delete(odbPath); end
        if isfile(txtPath), delete(txtPath); end

        % Run from WORK_DIR and pass basename only (Abaqus input= disallows spaces).
        cmdAbaqus = sprintf('%s job=%s input=%s.inp cpus=%d interactive', ...
            ABAQUS_CMD, jobName, jobName, N_CPUS);
        fprintf('Running %s\n', jobName);
        [statusA, outA] = system(cmdAbaqus);
        if statusA ~= 0 || ~isfile(odbPath)
            fprintf(2, '%s\n', outA);
            error('Abaqus failed for %s; inspect .msg/.dat/.sta.', jobName);
        end

        cmdExtract = sprintf('%s python %s %s.odb %s.txt %.12g', ...
            ABAQUS_CMD, 'ConfigRun_VolumeIntegration.py', ...
            jobName, jobName, TARGET_FREQUENCY);
        [statusP, outP] = system(cmdExtract);
        if statusP ~= 0 || ~isfile(txtPath)
            fprintf(2, '%s\n', outP);
            error('Volume-integrated homogenization failed for %s.', jobName);
        end
    end

    if ~isfile(txtPath)
        error('Missing homogenized output: %s', txtPath);
    end
    D = readmatrix(txtPath, 'FileType','text', 'Delimiter','\t', 'NumHeaderLines',1);
    if isempty(D), error('No numerical result in %s', txtPath); end
    [~,idxFreq] = min(abs(D(:,1)-TARGET_FREQUENCY));
    freq = D(idxFreq,1);
    Eprime = D(idxFreq,2)/1e6;
    Epp = D(idxFreq,3)/1e6;
    TanDelta = D(idxFreq,3)/abs(D(idxFreq,2));

    configMatrix = patternVT;
    config = bin2dec(binaryStr);
    Storage = D(idxFreq,2);
    Loss = D(idxFreq,3);
    save(fullfile(WORK_DIR,[jobName '.mat']), ...
        'configMatrix','config','Loss','Storage','freq','patternVT');

    row = table(npp,totalElements,freq,Eprime,Epp,TanDelta, ...
        'VariableNames',{'ElementsPerPixelXY','TotalElements','Frequency_Hz', ...
        'Eprime_MPa','Epp_MPa','TanDelta'});
    results = [results; row]; %#ok<AGROW>
end

results = sortrows(results,'TotalElements');
writetable(results,fullfile(WORK_DIR,'VT_AttachedPattern_MeshSensitivity.csv'));
disp(results);

%% Relative errors against the finest mesh in this coarse-mesh series.
ref = results(end,:);
results.Error_Eprime_pct = abs(results.Eprime_MPa-ref.Eprime_MPa) ./ max(abs(ref.Eprime_MPa),eps)*100;
results.Error_Epp_pct = abs(results.Epp_MPa-ref.Epp_MPa) ./ max(abs(ref.Epp_MPa),eps)*100;
results.Error_TanDelta_pct = abs(results.TanDelta-ref.TanDelta) ./ max(abs(ref.TanDelta),eps)*100;
writetable(results,fullfile(WORK_DIR,'VT_AttachedPattern_MeshSensitivity_withErrors.csv'));

%% Plot homogenized properties against element count (logarithmic x-axis).
fig = figure('Color','w','Units','inches','Position',[1 1 7.2 5.4]);
tiledlayout(3,1,'TileSpacing','compact','Padding','compact');

nexttile;
semilogx(results.TotalElements,results.Eprime_MPa,'-o', ...
    'Color',phaseColor.Stiff,'MarkerFaceColor',phaseColor.Stiff, ...
    'MarkerEdgeColor',[0.2 0.2 0.2],'LineWidth',1.5,'MarkerSize',6);
grid on; ylabel("E' (MPa)"); title('VT mesh sensitivity — attached 6 x 6 pattern','FontWeight','normal');
markSelectedMesh(gca, results, selectedMeshPerPixel, results.Eprime_MPa);

nexttile;
semilogx(results.TotalElements,results.Epp_MPa,'-o', ...
    'Color',phaseColor.Visco,'MarkerFaceColor',phaseColor.Visco, ...
    'MarkerEdgeColor',[0.2 0.2 0.2],'LineWidth',1.5,'MarkerSize',6);
grid on; ylabel("E'' (MPa)");
markSelectedMesh(gca, results, selectedMeshPerPixel, results.Epp_MPa);

nexttile;
semilogx(results.TotalElements,results.TanDelta,'-o', ...
    'Color',[0.35 0.35 0.35],'MarkerFaceColor',[0.35 0.35 0.35], ...
    'MarkerEdgeColor',[0.15 0.15 0.15],'LineWidth',1.5,'MarkerSize',6);
grid on; ylabel('tan \delta'); xlabel('Total number of C3D8R elements');
markSelectedMesh(gca, results, selectedMeshPerPixel, results.TanDelta);

set(findall(fig,'Type','axes'),'FontName','Times New Roman','FontSize',11,'LineWidth',0.8);
% Add the 6x6 VT pattern with very thin black pixel boundaries; no text label.
axInset = axes('Parent',fig,'Position',[0.79 0.78 0.12 0.12]);
imagesc(axInset,patternVT);
colormap(axInset,[phaseColor.Visco; phaseColor.Stiff]);
axis(axInset,'image'); set(axInset,'YDir','reverse');
set(axInset,'XTick',[],'YTick',[],'Box','on','LineWidth',0.5);
xlim(axInset,[0.5 6.5]); ylim(axInset,[0.5 6.5]); hold(axInset,'on');
for rr = 0.5:1:6.5
    plot(axInset,[0.5 6.5],[rr rr],'k-','LineWidth',0.35);
end
for cc = 0.5:1:6.5
    plot(axInset,[cc cc],[0.5 6.5],'k-','LineWidth',0.35);
end
hold(axInset,'off');

print(fig,fullfile(WORK_DIR,'VT_AttachedPattern_MeshSensitivity.png'),'-dpng','-r600');
print(fig,fullfile(WORK_DIR,'VT_AttachedPattern_MeshSensitivity.pdf'),'-dpdf','-painters');
savefig(fig,fullfile(WORK_DIR,'VT_AttachedPattern_MeshSensitivity.fig'));

%% Plot relative errors on log element-count axis.
figErr = figure('Color','w','Units','inches','Position',[1 1 6.5 4.2]);
semilogx(results.TotalElements,results.Error_Eprime_pct,'-o', ...
    'Color',phaseColor.Stiff,'MarkerFaceColor',phaseColor.Stiff,'LineWidth',1.4); hold on;
semilogx(results.TotalElements,results.Error_Epp_pct,'-s', ...
    'Color',phaseColor.Visco,'MarkerFaceColor',phaseColor.Visco,'LineWidth',1.4);
semilogx(results.TotalElements,results.Error_TanDelta_pct,'-^', ...
    'Color',[0.35 0.35 0.35],'MarkerFaceColor',[0.35 0.35 0.35],'LineWidth',1.4);
markSelectedMesh(gca, results, selectedMeshPerPixel, results.Error_Eprime_pct);
yline(2,'k--','2% reference','LabelHorizontalAlignment','left');
grid on; xlabel('Total number of C3D8R elements'); ylabel('Relative error (%)');
legend("E'", "E''", 'tan \delta', 'Location','best');
title('Relative difference from finest mesh in this series','FontWeight','normal');
set(gca,'FontName','Times New Roman','FontSize',11,'LineWidth',0.8);
print(figErr,fullfile(WORK_DIR,'VT_AttachedPattern_RelativeErrors.png'),'-dpng','-r600');
print(figErr,fullfile(WORK_DIR,'VT_AttachedPattern_RelativeErrors.pdf'),'-dpdf','-painters');
savefig(figErr,fullfile(WORK_DIR,'VT_AttachedPattern_RelativeErrors.fig'));

fprintf('\nCompleted VT-only coarse mesh study for the attached pattern.\n');

%% ------------------------------------------------------------------------
function markSelectedMesh(ax, T, selectedNpp, yData)
    % Highlight the selected 24x24x2 mesh with an unfilled green circle.
    idx = find(T.ElementsPerPixelXY == selectedNpp, 1);
    if isempty(idx), return; end
    hold(ax,'on');
    plot(ax, T.TotalElements(idx), yData(idx), 'o', ...
        'LineStyle','none','MarkerSize',14,'MarkerFaceColor','none', ...
        'MarkerEdgeColor',[0.00 0.60 0.18],'LineWidth',2.0, ...
        'HandleVisibility','off');
    hold(ax,'off');
end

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
