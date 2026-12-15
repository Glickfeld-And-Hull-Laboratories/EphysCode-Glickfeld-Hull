function s = lgn_make_stimulus(p,wv,sph,gratingContrast)
%LGN_MAKE_STIMULUS  Construct grating/plaid phase and contrast arrays.

s.oris = 0:30:330;
s.phh = 0:pi/4:7*pi/4;
s.phs = 0:pi/30:2*pi-pi/30;
s.rphs = 0:-pi/30:-2*pi+pi/30;
s.plaidPhasesDeg = s.phh*180/pi;

nOri = numel(s.oris);
nPlaid = numel(s.phh);
nc = numel(p.xs);
X = {p.xs,p.xs2,p.xsoff,p.xs2off};
Y = {p.ys,p.ys2,p.ysoff,p.ys2off};
lag = [0 sph 0 sph];
polarity = [0 0 pi pi];
naff = 4*nc;

s.component1DirectionsDeg = s.oris+60;
s.component2DirectionsDeg = s.oris-60;
s.componentSeparationDeg = mod( ...
    s.component1DirectionsDeg-s.component2DirectionsDeg,360);
s.wavevector1 = zeros(nOri,2);
s.wavevector2 = zeros(nOri,2);
for orientationIndex = 1:nOri
    s.wavevector1(orientationIndex,:) = phase_gradient( ...
        wv,s.component1DirectionsDeg(orientationIndex));
    s.wavevector2(orientationIndex,:) = phase_gradient( ...
        wv,s.component2DirectionsDeg(orientationIndex));
end
s.deltaWavevector = s.wavevector2-s.wavevector1;
s.deltaWavevectorMagnitude = sqrt(sum(s.deltaWavevector.^2,2))';
s.translationFraction = rand-0.5;
s.relativeTranslationPeriodDeg = 2*pi./s.deltaWavevectorMagnitude;
s.translationDistanceDeg = ...
    s.translationFraction*s.relativeTranslationPeriodDeg;
s.stimulusShiftDeg = zeros(nOri,2);
for orientationIndex = 1:nOri
    direction = s.deltaWavevector(orientationIndex,:)/ ...
        s.deltaWavevectorMagnitude(orientationIndex);
    s.stimulusShiftDeg(orientationIndex,:) = ...
        -s.translationDistanceDeg(orientationIndex)*direction;
end

s.inducedRelativePhaseRad = -sum( ...
    s.deltaWavevector.*s.stimulusShiftDeg,2)';
s.inducedRelativePhaseWrappedRad = wrap_phase( ...
    s.inducedRelativePhaseRad);
s.inducedRelativePhaseDeg = ...
    s.inducedRelativePhaseWrappedRad*180/pi;
s.translationSource = 'random_uniform_relative_period';
s.randomPlaidPhaseUsed = false;
s.rigidTranslationAppliedToBothComponents = true;

s.grph = zeros(nOri,naff);
s.gramp = gratingContrast*ones(nOri,naff);
s.plph = zeros(nOri,nPlaid,naff);
s.plamp = zeros(nOri,nPlaid,naff);

for orientationIndex = 1:nOri
    for populationIndex = 1:4
        for afferentIndex = 1:nc
            index = (populationIndex-1)*nc+afferentIndex;
            xy = [X{populationIndex}(afferentIndex), ...
                Y{populationIndex}(afferentIndex)]- ...
                s.stimulusShiftDeg(orientationIndex,:);

            [~,phase] = sin2d(xy,wv,0,s.oris(orientationIndex));
            s.grph(orientationIndex,index) = ...
                phase+lag(populationIndex)+polarity(populationIndex);

            [~,phase1] = sin2d(xy,wv,0, ...
                s.component1DirectionsDeg(orientationIndex));
            first = sin(phase1+lag(populationIndex))+ ...
                1i*cos(phase1+lag(populationIndex));

            for plaidIndex = 1:nPlaid
                [~,phase2] = sin2d(xy,wv,s.phh(plaidIndex), ...
                    s.component2DirectionsDeg(orientationIndex));
                second = sin(phase2+lag(populationIndex))+ ...
                    1i*cos(phase2+lag(populationIndex));
                combined = first+second;
                s.plph(orientationIndex,plaidIndex,index) = ...
                    angle(combined)+polarity(populationIndex);
                s.plamp(orientationIndex,plaidIndex,index) = ...
                    gratingContrast*abs(combined);
            end
        end
    end
end

end


function gradient = phase_gradient(wv,orientationDeg)

step = max(abs(wv)*1e-6,1e-9);
[~,p0] = sin2d([0 0],wv,0,orientationDeg);
[~,px] = sin2d([step 0],wv,0,orientationDeg);
[~,py] = sin2d([0 step],wv,0,orientationDeg);
gradient = [wrap_phase(px-p0),wrap_phase(py-p0)]/step;

end


function phase = wrap_phase(phase)

phase = mod(phase+pi,2*pi)-pi;

end
