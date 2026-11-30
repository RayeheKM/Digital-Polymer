%% VT intra-pixel temperature-gradient sensitivity study
% Runs uniform Visco baseline and prescribed temperature-gradient cases.
% IMPORTANT: This is a thermomechanical sensitivity model, not a heat-transfer
% simulation. The prescribed temperature profile is mapped to interpolated
% Visco-to-Soft material response at 1 Hz.

clc; clear; close all;
WORK_DIR = fileparts(mfilename('fullpath'));
if isempty(WORK_DIR), WORK_DIR = pwd; end
ABAQUS_CMD = 'abaqus'; % update if required
N_CPUS = 4;
TARGET_FREQUENCY = 1.0;
RUN_ABAQUS = true;

cases = { ...
    'VT_Uniform_55C', 55; ...
    'VT_ViscoGradient_55_to_60C', 60; ...
    'VT_ViscoGradient_55_to_65C', 65; ...
    'VT_ViscoGradient_55_to_70C', 70; ...
    'VT_ViscoGradient_55_to_80C', 80};

oldDir = pwd;
cleanupObj = onCleanup(@() cd(oldDir));
cd(WORK_DIR);

% Create visual maps of the prescribed temperature profiles before running jobs.
% Visco pixels transition from the Visco color (55 C) toward the Soft color
% (80 C) from left to right; Stiff pixels remain at their nominal state.
patternVT = [ ...
    0 0 0 0 0 0; ...
    1 0 0 0 1 0; ...
    0 0 1 0 0 1; ...
    0 0 0 1 1 0; ...
    1 1 1 1 1 1; ...
    0 0 0 0 0 0];
plotTemperaturePatterns(WORK_DIR, patternVT, [55 60 65 70 80]);

if ~isfile(fullfile(WORK_DIR,'ConfigRun_VolumeIntegration.py'))
    error('Missing ConfigRun_VolumeIntegration.py in %s',WORK_DIR);
end

Results = table();
for ic = 1:size(cases,1)
    job = cases{ic,1};
    inp = [job '.inp'];
    if ~isfile(fullfile(WORK_DIR,inp))
        error('Missing input deck: %s',fullfile(WORK_DIR,inp));
    end
    odb = [job '.odb']; txt = [job '_homogenized.txt'];
    fprintf('\n====================================================\n');
    fprintf('Case %d/%d: %s (nominal hot-side temperature %.1f C)\n',ic,size(cases,1),job,cases{ic,2});
    if RUN_ABAQUS
        if isfile(odb), delete(odb); end
        if isfile(txt), delete(txt); end
        cmd = sprintf('%s job=%s input=%s cpus=%d interactive',ABAQUS_CMD,job,inp,N_CPUS);
        fprintf('Running Abaqus: %s\n',cmd);
        [status,out] = system(cmd);
        if status~=0 || ~isfile(odb)
            fprintf(2,'%s\n',out);
            error('Abaqus failed for %s. Inspect its .msg/.dat/.sta files.',job);
        end
        cmdp = sprintf('%s python ConfigRun_VolumeIntegration.py %s %s %.12g',ABAQUS_CMD,odb,txt,TARGET_FREQUENCY);
        fprintf('Running homogenization: %s\n',cmdp);
        [statusp,outp] = system(cmdp);
        if statusp~=0 || ~isfile(txt)
            fprintf(2,'%s\n',outp);
            error('Homogenization failed for %s.',job);
        end
    end
    if ~isfile(txt), error('Missing result file: %s',txt); end
    D = readmatrix(txt,'FileType','text','Delimiter','\t','NumHeaderLines',1);
    [~,ii] = min(abs(D(:,1)-TARGET_FREQUENCY));
    Ep = D(ii,2)/1e6; El = D(ii,3)/1e6;
    row = table(string(job),cases{ic,2},D(ii,1),Ep,El,El/abs(Ep), ...
        'VariableNames',{'Case','HotSideTemperature_C','Frequency_Hz','Storage_MPa','Loss_MPa','TanDelta'});
    Results = [Results; row]; %#ok<AGROW>
    fprintf("Storage = %.6g MPa | Loss = %.6g MPa | tan(delta) = %.6g\n",Ep,El,El/abs(Ep));
end

baseline = Results.Storage_MPa(1);
Results.StorageChange_pct = 100*(Results.Storage_MPa-baseline)/abs(baseline);
Results.LossChange_pct = 100*(Results.Loss_MPa-Results.Loss_MPa(1))/abs(Results.Loss_MPa(1));
Results.TanDeltaChange_pct = 100*(Results.TanDelta-Results.TanDelta(1))/abs(Results.TanDelta(1));
writetable(Results,fullfile(WORK_DIR,'VT_TemperatureGradient_Comparison.csv'));
save(fullfile(WORK_DIR,'VT_TemperatureGradient_Comparison.mat'),'Results');
fprintf('\n===== TEMPERATURE-GRADIENT COMPARISON =====\n');
disp(Results);


function plotTemperaturePatterns(workDir, patternVT, hotTemps)
% Render a 6x6 architecture map for each prescribed temperature profile.
% 0 = Visco; 1 = Stiff. Visco is shown with a continuous gold-to-red
% left-to-right color gradient; Stiff remains blue.

viscoRGB = [217 190 102]/255; % manuscript Visco gold
softRGB  = [204 102 102]/255; % manuscript Soft red
stiffRGB = [102 139 204]/255; % manuscript Stiff blue
whiteRGB = [1 1 1];

nPix = 80;                 % raster resolution within each 3-mm pixel
n = size(patternVT,1);
profiles = hotTemps(:)';
fig = figure('Color','w','Name','VT prescribed temperature profiles', ...
    'Position',[100 100 1250 760]);
t = tiledlayout(fig,2,3,'TileSpacing','compact','Padding','compact');

for k = 1:numel(profiles)
    hotT = profiles(k);
    rgbImage = zeros(n*nPix,n*nPix,3);
    for r = 1:n
        for c = 1:n
            rr = (r-1)*nPix + (1:nPix);
            cc = (c-1)*nPix + (1:nPix);
            if patternVT(r,c)==1
                cellRGB = repmat(reshape(stiffRGB,1,1,3),nPix,nPix,1);
            else
                cellRGB = zeros(nPix,nPix,3);
                for ix = 1:nPix
                    fracX = (ix-1)/(nPix-1);
                    % Linear prescribed temperature: 55 C at left to hotT at right.
                    % Color is linearly blended from Visco gold to Soft red.
                    tempHere = 55 + fracX*(hotT-55);
                    if hotT==55
                        blend = 0;
                    else
                        blend = (tempHere-55)/(80-55);
                    end
                    blend = max(0,min(1,blend));
                    thisRGB = (1-blend)*viscoRGB + blend*softRGB;
                    cellRGB(:,ix,1) = thisRGB(1);
                    cellRGB(:,ix,2) = thisRGB(2);
                    cellRGB(:,ix,3) = thisRGB(3);
                end
            end
            rgbImage(rr,cc,:) = cellRGB;
        end
    end

    ax = nexttile(t,k);
    image(ax,rgbImage);
    axis(ax,'image'); axis(ax,'off');
    set(ax,'YDir','reverse');
    hold(ax,'on');
    for q=0:n
        xline(ax,q*nPix+0.5,'w-','LineWidth',1.2);
        yline(ax,q*nPix+0.5,'w-','LineWidth',1.2);
    end
    if hotT==55
        title(ax,'Uniform Visco: 55 ^\circC','FontWeight','bold');
    else
        title(ax,sprintf('Visco gradient: 55–%.0f ^\\circC',hotT),'FontWeight','bold');
    end
end

% Shared legend / explanation in the sixth tile.
ax = nexttile(t,6); axis(ax,'off'); hold(ax,'on');
text(ax,0.02,0.92,'Temperature-profile key','FontWeight','bold','FontSize',13,'Units','normalized');
% Color swatch for the gradient
[xg,yg] = meshgrid(linspace(0,1,100),linspace(0,1,12)); %#ok<ASGLU>
grad = zeros(12,100,3);
for j=1:100
    col=(1-xg(1,j))*viscoRGB+xg(1,j)*softRGB;
    grad(:,j,1)=col(1); grad(:,j,2)=col(2); grad(:,j,3)=col(3);
end
image(ax,[0.04 0.88],[0.58 0.76],grad);
text(ax,0.04,0.49,'Visco (55 ^\circC)','Units','normalized','FontSize',10);
text(ax,0.88,0.49,'Soft (80 ^\circC)','Units','normalized','FontSize',10,'HorizontalAlignment','right');
rectangle(ax,'Position',[0.04 0.25 0.12 0.10],'FaceColor',stiffRGB,'EdgeColor','none','Units','normalized');
text(ax,0.20,0.30,'Stiff pixels (unchanged)','Units','normalized','FontSize',10);
text(ax,0.04,0.08,{'Each Visco pixel has a left-to-right prescribed gradient.', ...
    'This is a visualization of the input profile, not a solved', ...
    'heat-transfer temperature field.'},'Units','normalized','FontSize',9);

sgtitle(t,'Prescribed temperature profiles in the 6×6 VT architecture','FontWeight','bold','FontSize',15);
exportgraphics(fig,fullfile(workDir,'VT_TemperatureGradient_Patterns.png'),'Resolution',300);
exportgraphics(fig,fullfile(workDir,'VT_TemperatureGradient_Patterns.pdf'),'ContentType','vector');
savefig(fig,fullfile(workDir,'VT_TemperatureGradient_Patterns.fig'));
close(fig);
fprintf('Saved temperature-pattern plots: VT_TemperatureGradient_Patterns.png/.pdf/.fig\n');
end
