%% Circular Visco inclusions in a continuous Stiff matrix: VT example
% Uses the exact 6x6 VT pattern from the mesh-sensitivity study.
% 0 = Visco pixel; 1 = Stiff pixel.
%
% Geometry:
%   Overall size: 18 x 18 x 0.3 mm
%   Pixel size:   3 x 3 mm
%   Visco circles: diameter = 3 mm, radius = 1.5 mm
%   Mesh: 24 x 24 elements per pixel in x-y, 2 through thickness
%   Element: C3D8R
%
% Workflow:
%   1. Read exact material definitions from SampleConfig03.inp.
%   2. Generate a conforming structured mesh with element-wise phase assignment.
%      The circular boundary is represented by the selected mesh resolution
%      (element-centroid classification; a staircase approximation).
%   3. Write Abaqus INP.
%   4. Run Abaqus/Standard steady-state dynamics at 1 Hz.
%   5. Run ConfigRun_VolumeIntegration.py for complex volume homogenization.
%   6. Save CSV and MAT results.
%
% IMPORTANT: This model changes BOTH shape and Visco phase fraction relative
% to square pixels: a circle of diameter a has area pi/4 times the square area.

clc; clear; close all;

%% USER SETTINGS
WORK_DIR = fileparts(mfilename('fullpath'));
BASE_INP = fullfile(WORK_DIR,'SampleConfig03.inp');
INP_FILE = fullfile(WORK_DIR,'CircularVT_24x24x2.inp');
JOB_NAME = 'CircularVT_24x24x2';
CONFIG_RUN = fullfile(WORK_DIR,'ConfigRun_VolumeIntegration.py');

ABAQUS_CMD = 'abaqus';   % Change if your Abaqus command is different
N_CPUS = 4;
TARGET_FREQUENCY = 1.0;
RUN_ABAQUS = true;
REGENERATE_INP = true;

%% Geometry and mesh (SI units, consistent with original model)
nPixel = 6;
nPerPixel = 24;
nx = nPixel*nPerPixel;
ny = nPixel*nPerPixel;
nz = 2;

xMin = 0.0;   xMax = 0.018;
yMin = -0.006; yMax = 0.012;
zMin = 0.0;   zMax = 0.0003;

pixelSize = (xMax-xMin)/nPixel;  % 3 mm
circleRadius = pixelSize/2;      % 1.5 mm
circleDiameter = 2*circleRadius;

% Exact binary pattern from the attached VT mesh-test design.
% Top row first: 0 = Visco; 1 = Stiff.
patternVT = [ ...
    0 0 0 0 0 0; ...
    1 0 0 0 1 0; ...
    0 0 1 0 0 1; ...
    0 0 0 1 1 0; ...
    1 1 1 1 1 1; ...
    0 0 0 0 0 0];

assert(abs((xMax-xMin)-(yMax-yMin)) < 1e-12, ...
    'This implementation assumes square 3x3 mm pixels.');
assert(mod(nx,nPixel)==0 && mod(ny,nPixel)==0);

if ~isfile(BASE_INP), error('Missing SampleConfig03.inp in %s',WORK_DIR); end
if ~isfile(CONFIG_RUN), error('Missing ConfigRun_VolumeIntegration.py'); end

%% Generate the circular-inclusion INP
if REGENERATE_INP
    fprintf('Generating %s ...\n',INP_FILE);
    materialLines = extractMaterialBlock(BASE_INP);
    writeCircularInp(INP_FILE,materialLines,patternVT,nx,ny,nz, ...
        xMin,xMax,yMin,yMax,zMin,zMax,circleRadius,TARGET_FREQUENCY);
end

if ~isfile(INP_FILE), error('Input deck not found: %s',INP_FILE); end

%% Run Abaqus and homogenize
% Run Abaqus from WORK_DIR and pass only the deck filename. Abaqus rejects
% whitespace in the value of its input= command-line option, even if quoted.
originalDir = pwd;
restoreDir = onCleanup(@() cd(originalDir));
cd(WORK_DIR);
fprintf('MATLAB working directory: %s\n', originalDir);
fprintf('Abaqus working directory: %s\n', pwd);
fprintf('Abaqus input deck: %s\n', INP_FILE);
fprintf('INP exists: %d\n', isfile(INP_FILE));

odbFile = fullfile(WORK_DIR,[JOB_NAME '.odb']);
txtFile = fullfile(WORK_DIR,[JOB_NAME '_homogenized.txt']);

if RUN_ABAQUS
    if isfile(odbFile), delete(odbFile); end
    if isfile(txtFile), delete(txtFile); end

    % IMPORTANT: use only the input filename here, not the absolute path.
    % The current directory is already WORK_DIR, so Abaqus can find the deck
    % even when WORK_DIR itself contains spaces.
    cmd = sprintf('%s job=%s input=%s cpus=%d interactive', ...
        ABAQUS_CMD,JOB_NAME,[JOB_NAME '.inp'],N_CPUS);
    fprintf('\nRunning Abaqus:\n%s\n',cmd);
    [statusA,outA] = system(cmd);
    if statusA~=0 || ~isfile(odbFile)
        fprintf(2,'%s\n',outA);
        error('Abaqus failed. Inspect %s.msg, %s.dat, and %s.sta.', ...
            JOB_NAME,JOB_NAME,JOB_NAME);
    end

    cmdPost = sprintf('%s python ConfigRun_VolumeIntegration.py %s.odb %s %.12g', ...
        ABAQUS_CMD,JOB_NAME,[JOB_NAME '_homogenized.txt'],TARGET_FREQUENCY);
    fprintf('\nRunning volume-integrated homogenization:\n%s\n',cmdPost);
    [statusP,outP] = system(cmdPost);
    if statusP~=0 || ~isfile(txtFile)
        fprintf(2,'%s\n',outP);
        error('Homogenization failed. Check the ODB and postprocessor output.');
    end
end

if ~isfile(txtFile)
    error('Missing homogenized output: %s',txtFile);
end

D = readmatrix(txtFile,'FileType','text','Delimiter','\t','NumHeaderLines',1);
if isempty(D), error('No numerical data found in %s',txtFile); end
[~,iF] = min(abs(D(:,1)-TARGET_FREQUENCY));

frequency = D(iF,1);
Eprime_Pa = D(iF,2);
Epp_Pa = D(iF,3);
tanDelta = Epp_Pa/abs(Eprime_Pa);

Result = table(frequency,Eprime_Pa/1e6,Epp_Pa/1e6,tanDelta, ...
    'VariableNames',{'Frequency_Hz','Storage_MPa','Loss_MPa','TanDelta'});
writetable(Result,fullfile(WORK_DIR,'CircularVT_HomogenizedResult.csv'));
save(fullfile(WORK_DIR,'CircularVT_HomogenizedResult.mat'), ...
    'Result','patternVT','circleRadius','circleDiameter','nPerPixel','nz');

fprintf('\n===== CIRCULAR VT HOMOGENIZED RESPONSE =====\n');
disp(Result);
fprintf('Visco circular inclusion diameter = %.3f mm\n',circleDiameter*1e3);
fprintf('Visco area fraction within each Visco-designated pixel = %.4f %%\n', ...
    100*pi/4);
fprintf('Total elements = %d\n',nx*ny*nz);

%% ------------------------------------------------------------------------
function materialLines = extractMaterialBlock(baseInp)
    L = readlines(baseInp);
    iMat = find(startsWith(strtrim(L),'*Material, name=Soft','IgnoreCase',true),1);
    iStep = find(startsWith(strtrim(L),'*Step, name=Step-1','IgnoreCase',true),1);
    if isempty(iMat) || isempty(iStep) || iStep<=iMat
        error('Could not locate material definitions / Step-1 in SampleConfig03.inp.');
    end
    materialLines = L(iMat:iStep-1);
end

function writeCircularInp(outFile,materialLines,pattern,nx,ny,nz, ...
    xMin,xMax,yMin,yMax,zMin,zMax,R,targetFreq)

    npx = nx/6; npy = ny/6;
    dx = (xMax-xMin)/nx;
    dy = (yMax-yMin)/ny;
    dz = (zMax-zMin)/nz;

    fid = fopen(outFile,'w');
    if fid<0, error('Cannot create %s',outFile); end
    cleaner = onCleanup(@() fclose(fid));

    fprintf(fid,'*Heading\n');
    fprintf(fid,'** Circular Visco inclusions in continuous Stiff matrix\n');
    fprintf(fid,'** 6x6 VT pattern; C3D8R; circular boundaries approximated by mesh\n');
    fprintf(fid,'*Preprint, echo=NO, model=NO, history=NO, contact=NO\n');
    fprintf(fid,'*Part, name=Part-1\n*Node\n');

    for k=0:nz
        z=zMin+k*dz;
        for j=0:ny
            y=yMin+j*dy;
            for i=0:nx
                x=xMin+i*dx;
                fprintf(fid,'%d, %.12g, %.12g, %.12g\n',nodeID(i,j,k,nx,ny),x,y,z);
            end
        end
    end

    fprintf(fid,'*Element, type=C3D8R\n');
    viscoIDs = zeros(nx*ny*nz,1);
    stiffIDs = zeros(nx*ny*nz,1);
    nV=0; nT=0; e=0;

    for k=0:nz-1
        for j=0:ny-1
            y = yMin+(j+0.5)*dy;
            rowTop = 6-floor(j/npy);
            for i=0:nx-1
                x = xMin+(i+0.5)*dx;
                col = floor(i/npx)+1;
                isViscoPixel = (pattern(rowTop,col)==0);

                isVisco = false;
                if isViscoPixel
                    cx = xMin+(col-0.5)*(xMax-xMin)/6;
                    cy = yMin+(6-rowTop+0.5)*(yMax-yMin)/6;
                    isVisco = ((x-cx)^2+(y-cy)^2) <= R^2;
                end

                e=e+1;
                n1=nodeID(i,j,k,nx,ny);
                n2=nodeID(i+1,j,k,nx,ny);
                n3=nodeID(i+1,j+1,k,nx,ny);
                n4=nodeID(i,j+1,k,nx,ny);
                n5=nodeID(i,j,k+1,nx,ny);
                n6=nodeID(i+1,j,k+1,nx,ny);
                n7=nodeID(i+1,j+1,k+1,nx,ny);
                n8=nodeID(i,j+1,k+1,nx,ny);
                fprintf(fid,'%d, %d, %d, %d, %d, %d, %d, %d, %d\n', ...
                    e,n1,n2,n3,n4,n5,n6,n7,n8);

                if isVisco
                    nV=nV+1; viscoIDs(nV)=e;
                else
                    nT=nT+1; stiffIDs(nT)=e;
                end
            end
        end
    end

    viscoIDs=viscoIDs(1:nV);
    stiffIDs=stiffIDs(1:nT);
    writeElset(fid,'ELSET_VISCO_CIRCLES',viscoIDs);
    writeElset(fid,'ELSET_STIFF_MATRIX',stiffIDs);
    fprintf(fid,'*Solid Section, elset=ELSET_VISCO_CIRCLES, material=Visco\n,\n');
    fprintf(fid,'*Solid Section, elset=ELSET_STIFF_MATRIX, material=Stiff\n,\n');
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
    writeNset(fid,'Set-23',left);
    writeNset(fid,'Set-24',nodeID(0,0,0,nx,ny));
    writeNset(fid,'Set-25',right);
    fprintf(fid,'*End Assembly\n');

    for m=1:numel(materialLines)
        fprintf(fid,'%s\n',materialLines(m));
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
    clear cleaner;
end

function id=nodeID(i,j,k,nx,ny)
    id=i+(nx+1)*(j+(ny+1)*k)+1;
end

function writeElset(fid,name,ids)
    fprintf(fid,'*Elset, elset=%s\n',name);
    for q=1:16:numel(ids)
        q2=min(q+15,numel(ids));
        fprintf(fid,'%d, ',ids(q:q2-1));
        fprintf(fid,'%d\n',ids(q2));
    end
end

function writeNset(fid,name,ids)
    fprintf(fid,'*Nset, nset=%s, instance=Part-1-1\n',name);
    ids=ids(:);
    for q=1:16:numel(ids)
        q2=min(q+15,numel(ids));
        fprintf(fid,'%d, ',ids(q:q2-1));
        fprintf(fid,'%d\n',ids(q2));
    end
end
