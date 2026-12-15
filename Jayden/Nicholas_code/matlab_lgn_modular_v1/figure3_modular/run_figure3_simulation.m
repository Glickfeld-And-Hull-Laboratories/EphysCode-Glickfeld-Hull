%% Search once and save complete response data used by Figure 3 C-E.
clear; close all; clc
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))),'matlab_lgn_modular'))

cfg = struct('seed',1,'nSearch',400,'nc',12,'thresh',0.05,'c50',10, ...
    'SF',0.05,'majorRange',[12 22],'arRange',[1.2 3], ...
    'lagoffset',4,'TF',2,'tau',0.18,'zThr',1.28, ...
    'phaseIdx',[1 3 5 7]);
cfg.wv = 1/cfg.SF; cfg.onoffoffset = [cfg.wv/4 0];
cfg.sph = 2*pi*cfg.TF*cfg.tau;
outDir = fullfile('lgn_results','figure3_search');
if ~exist(outDir,'dir'), mkdir(outDir); end

rng(cfg.seed); empty = struct('seed',[],'major',[],'ar',[],'sx',[],'sy',[], ...
    'Zp',[],'Zc',[],'isPDS',[],'isCDS',[],'score',[]);
candidates = repmat(empty,cfg.nSearch,1);
for i = 1:cfg.nSearch
    rng(i); major = cfg.majorRange(1)+diff(cfg.majorRange)*rand;
    ar = cfg.arRange(1)+diff(cfg.arRange)*rand; sy = major/4; sx = sy/ar;
    [~,~,~,Zp,Zc] = lgnaggregateONOFF(sx,sy,cfg.nc,cfg.thresh, ...
        cfg.onoffoffset,cfg.c50,cfg.SF,cfg.lagoffset,cfg.sph,[]);
    zp = Zp(cfg.phaseIdx); zc = Zc(cfg.phaseIdx);
    pds = zp>cfg.zThr & zp-zc>cfg.zThr;
    cds = zc>cfg.zThr & zc-zp>cfg.zThr;
    candidates(i) = struct('seed',i,'major',major,'ar',ar,'sx',sx,'sy',sy, ...
        'Zp',Zp,'Zc',Zc,'isPDS',pds,'isCDS',cds, ...
        'score',max(abs(zp-zc)));
end

p = find(arrayfun(@(x)any(x.isPDS),candidates));
c = find(arrayfun(@(x)~any(x.isPDS)&&any(x.isCDS),candidates));
[~,ip] = max([candidates(p).score]); [~,ic] = max([candidates(c).score]);
selected = [p(ip) c(ic)]; classes = {'PDS','CDS'};

plotCellList = cell(2,1);
for i = 1:2
    q = candidates(selected(i)); rng(q.seed);
    major = cfg.majorRange(1)+diff(cfg.majorRange)*rand; %#ok<NASGU>
    ar = cfg.arRange(1)+diff(cfg.arRange)*rand; %#ok<NASGU>
    [os,osv,ds,Zp,Zc,Zpv,Zcv,rfAR,peakDSI,peakOSI,info] = ...
        lgnaggregateONOFF(q.sx,q.sy,cfg.nc,cfg.thresh,cfg.onoffoffset, ...
        cfg.c50,cfg.SF,cfg.lagoffset,cfg.sph,[]);
    q.class = classes{i}; q.Zp = Zp; q.Zc = Zc; q.Zpv = Zpv; q.Zcv = Zcv;
    q.os = os; q.osv = osv; q.ds = ds; q.rfAR = rfAR;
    q.peakDSI = peakDSI; q.peakOSI = peakOSI; q.info = info;
    plotCellList{i} = q;
end
plotCells = vertcat(plotCellList{:});

save(fullfile(outDir,'figure3_simulation.mat'),'plotCells','candidates','cfg')
fprintf('Saved simulation data to %s\n',outDir)
