function [Storage, Loss, freq] = EvalDesign(pos, jobname, BASE, WORK)
% DRYRUN test mode only (synthetic response, no Abaqus). The real evaluation is done in EvaluateAll.m.
    s = sum((pos==2).*(1:36)) + 1;  Storage = (50 + 10*sum(pos==2) - 5*sum(pos==0) + mod(s,7))*1e6;
    Loss = Storage*(0.1 + 0.02*sum(pos==1) + 0.001*mod(s,5)); freq = 1;
end
