%% Mild nested-square gradient study between Visco (55 C) and Stiff (30 C)
% In each Visco-designated pixel, five nested square shells are assigned
% temperatures increasing from the outer shell toward the center (55 C).
% The rest of the VT pattern remains Stiff at 30 C. Prescribed field only;
% this is NOT a coupled heat-transfer/cross-talk simulation.
clc; clear; close all;
WORK_DIR=fileparts(mfilename('fullpath')); if isempty(WORK_DIR), WORK_DIR=pwd; end
ABAQUS_CMD='abaqus'; N_CPUS=4; TARGET_FREQUENCY=1.0; RUN_ABAQUS=true;
cases={ ...
 'VT_Uniform_55C',55; ...
 'VT_ViscoStiff_Gradient_52p5_to_55C',55; ...
 'VT_ViscoStiff_Gradient_50_to_55C',55; ...
 'VT_ViscoStiff_Gradient_47p5_to_55C',55; ...
 'VT_ViscoStiff_Gradient_45_to_55C',55};
% Same VT pattern as the preceding sensitivity package; 0=Visco, 1=Stiff.
patternVT=[0 0 0 0 0 0; 1 0 0 0 1 0; 0 0 1 0 0 1; 0 0 0 1 1 0; 1 1 1 1 1 1; 0 0 0 0 0 0];
oldDir=pwd; cleanupObj=onCleanup(@()cd(oldDir)); cd(WORK_DIR);
plotPatterns(WORK_DIR,patternVT);
Results=table();
for k=1:size(cases,1)
 job=cases{k,1}; inp=[job '.inp']; odb=[job '.odb']; txt=[job '_homogenized.txt'];
 fprintf('\n===== CASE %d/%d: %s =====\n',k,size(cases,1),job);
 if ~isfile(inp), error('Missing input deck: %s',fullfile(WORK_DIR,inp)); end
 if RUN_ABAQUS
  if isfile(odb),delete(odb);end; if isfile(txt),delete(txt);end
  cmd=sprintf('%s job=%s input=%s cpus=%d interactive',ABAQUS_CMD,job,inp,N_CPUS);
  fprintf('Running Abaqus: %s\n',cmd); [st,out]=system(cmd);
  if st~=0 || ~isfile(odb),fprintf(2,'%s\n',out);error('Abaqus failed for %s; inspect .msg/.dat/.sta.',job);end
  cmdp=sprintf('%s python ConfigRun_VolumeIntegration.py %s %s %.12g',ABAQUS_CMD,odb,txt,TARGET_FREQUENCY);
  fprintf('Running homogenization: %s\n',cmdp); [sp,op]=system(cmdp);
  if sp~=0 || ~isfile(txt),fprintf(2,'%s\n',op);error('Homogenization failed for %s.',job);end
 end
 if ~isfile(txt),error('Missing homogenized file: %s',txt);end
 D=readmatrix(txt,'FileType','text','Delimiter','\t','NumHeaderLines',1); [~,ii]=min(abs(D(:,1)-TARGET_FREQUENCY));
 Ep=D(ii,2)/1e6; El=D(ii,3)/1e6;
 row=table(string(job),D(ii,1),Ep,El,El/abs(Ep),'VariableNames',{'Case','Frequency_Hz','Storage_MPa','Loss_MPa','TanDelta'});
 Results=[Results;row]; %#ok<AGROW>
 fprintf('Storage %.6g MPa | Loss %.6g MPa | tan(delta) %.6g\n',Ep,El,El/abs(Ep));
end
base=Results.Storage_MPa(1); Results.StorageChange_pct=100*(Results.Storage_MPa-base)/abs(base);
Results.LossChange_pct=100*(Results.Loss_MPa-Results.Loss_MPa(1))/abs(Results.Loss_MPa(1));
Results.TanDeltaChange_pct=100*(Results.TanDelta-Results.TanDelta(1))/abs(Results.TanDelta(1));
writetable(Results,fullfile(WORK_DIR,'VT_ViscoStiff_SmallGradient_Comparison.csv'));
save(fullfile(WORK_DIR,'VT_ViscoStiff_SmallGradient_Comparison.mat'),'Results');
fprintf('\n===== COMPARISON =====\n'); disp(Results);

function plotPatterns(wd,P)
% Nested square bands: outer-to-center temperatures are 50..55 or 45..55.
visco=[217 190 102]/255; stiff=[102 139 204]/255; cool=[171 164 128]/255;
profiles={[55 55 55 55 55],[52.5 53.125 53.75 54.375 55],[50 51.25 52.5 53.75 55],[47.5 49.375 51.25 53.125 55],[45 47.5 50 52.5 55]};
labels={'Uniform 55 C','2.5 C drop','5 C drop','7.5 C drop','10 C drop'};
n=6; q=80; fig=figure('Color','w','Position',[100 100 1500 850]); tl=tiledlayout(fig,2,3,'TileSpacing','compact','Padding','compact');
for k=1:3
  im=zeros(n*q,n*q,3); temps=profiles{k};
  for r=1:n, for c=1:n
    rr=(r-1)*q+(1:q); cc=(c-1)*q+(1:q);
    if P(r,c)==1
      cellim=repmat(reshape(stiff,1,1,3),q,q,1);
    else
      [x,y]=meshgrid(1:q,1:q); rho=max(abs(x-(q+1)/2),abs(y-(q+1)/2))/((q-1)/2);
      shell=max(1,min(5,6-ceil(rho*5))); cellim=zeros(q,q,3);
      for j=1:5
        % interpolate gold Visco to a cooler neutral/gold tone as T decreases
        frac=(temps(j)-30)/25; col=(1-frac)*stiff+frac*visco; mask=shell==j;
        for ch=1:3, a=cellim(:,:,ch); a(mask)=col(ch); cellim(:,:,ch)=a; end
      end
    end
    im(rr,cc,:)=cellim;
  end,end
  ax=nexttile(tl,k); image(ax,im); axis(ax,'image'); axis(ax,'off'); set(ax,'YDir','reverse'); hold(ax,'on');
  for j=0:n, xline(ax,j*q+.5,'w-','LineWidth',1.1); yline(ax,j*q+.5,'w-','LineWidth',1.1); end
  title(ax,labels{k},'FontWeight','bold');
end
sgtitle(tl,{'Nested-square temperature profiles within Visco pixels','Outer shell cooler; center remains at 55 C; Stiff pixels remain at 30 C'},'FontWeight','bold');
exportgraphics(fig,fullfile(wd,'VT_ViscoStiff_SmallGradient_Patterns.png'),'Resolution',300);
exportgraphics(fig,fullfile(wd,'VT_ViscoStiff_SmallGradient_Patterns.pdf'),'ContentType','vector'); savefig(fig,fullfile(wd,'VT_ViscoStiff_SmallGradient_Patterns.fig')); close(fig);
end
