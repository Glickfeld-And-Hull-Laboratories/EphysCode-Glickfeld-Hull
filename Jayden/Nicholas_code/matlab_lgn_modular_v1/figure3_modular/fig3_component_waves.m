function [t,g1,g2,sumWave] = fig3_component_waves(cellData,phaseIndex,directionIndex)
info = cellData.info; p = info.positionStruct;
groups = {p.xs,p.ys; p.xs2,p.ys2; p.xsoff,p.ysoff; p.xs2off,p.ys2off};
polarity = [0 0 pi pi]; lagPhase = [0 info.sph 0 info.sph];
t = deg2rad(info.temporalPhaseDeg);
if info.oris(directionIndex)>=180, t = -t; end
g1 = zeros(size(t)); g2 = g1;
for groupIndex = 1:4
    for afferentIndex = 1:numel(groups{groupIndex,1})
        xy = [groups{groupIndex,1}(afferentIndex),groups{groupIndex,2}(afferentIndex)]- ...
            info.stimulusShiftDeg(directionIndex,:);
        [~,p1] = sin2d(xy,info.wv,0,info.oris(directionIndex)+60);
        [~,p2] = sin2d(xy,info.wv,info.phh(phaseIndex),info.oris(directionIndex)-60);
        lag = lagPhase(groupIndex); pol = polarity(groupIndex);
        q1 = angle(sin(p1+lag)+1i*cos(p1+lag))+pol;
        q2 = angle(sin(p2+lag)+1i*cos(p2+lag))+pol;
        g1 = g1 + 0.5*cos(t+q1); g2 = g2 + 0.5*cos(t+q2);
    end
end
g1 = g1/(4*numel(p.xs)); g2 = g2/(4*numel(p.xs)); sumWave = g1+g2;
end
