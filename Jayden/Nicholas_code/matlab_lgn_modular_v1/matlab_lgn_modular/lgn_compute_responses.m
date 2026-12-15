function r = lgn_compute_responses(s,threshold,c50)
%LGN_COMPUTE_RESPONSES  Sum afferents and extract Vm/output F1 responses.

gramp = contrast_response(s.gramp,c50);
plamp = contrast_response(s.plamp,c50);
nOri = numel(s.oris);
nPlaid = numel(s.phh);
nTime = numel(s.phs);
naff = size(s.grph,2);

r.f1 = zeros(1,nOri);
r.f1v = zeros(1,nOri);
r.f1Complex = complex(zeros(1,nOri));
r.f1vComplex = complex(zeros(1,nOri));
r.pf1 = zeros(nPlaid,nOri);
r.pf1v = zeros(nPlaid,nOri);
r.vmGratingTime = zeros(nOri,nTime);
r.outputGratingTime = zeros(nOri,nTime);
r.vmPlaidTime = zeros(nPlaid,nOri,nTime);
r.outputPlaidTime = zeros(nPlaid,nOri,nTime);

for orientationIndex = 1:nOri
    if s.oris(orientationIndex) < 180
        timePhase = s.phs;
    else
        timePhase = s.rphs;
    end
    grating = zeros(1,nTime);
    plaid = zeros(nPlaid,nTime);

    for afferentIndex = 1:naff
        grating = grating+rect(gramp(orientationIndex,afferentIndex)* ...
            cos(timePhase+s.grph(orientationIndex,afferentIndex)));
        for plaidIndex = 1:nPlaid
            plaid(plaidIndex,:) = plaid(plaidIndex,:)+rect( ...
                plamp(orientationIndex,plaidIndex,afferentIndex)*cos( ...
                timePhase+s.plph(orientationIndex,plaidIndex,afferentIndex)));
        end
    end

    grating = grating/naff;
    output = rect(grating-threshold);
    r.vmGratingTime(orientationIndex,:) = grating;
    r.outputGratingTime(orientationIndex,:) = output;
    [r.f1v(orientationIndex),r.f1vComplex(orientationIndex)] = ...
        first_harmonic(grating);
    [r.f1(orientationIndex),r.f1Complex(orientationIndex)] = ...
        first_harmonic(output);

    plaid = plaid/naff;
    for plaidIndex = 1:nPlaid
        output = rect(plaid(plaidIndex,:)-threshold);
        r.vmPlaidTime(plaidIndex,orientationIndex,:) = ...
            reshape(plaid(plaidIndex,:),1,1,nTime);
        r.outputPlaidTime(plaidIndex,orientationIndex,:) = ...
            reshape(output,1,1,nTime);
        r.pf1v(plaidIndex,orientationIndex) = ...
            first_harmonic(plaid(plaidIndex,:));
        r.pf1(plaidIndex,orientationIndex) = first_harmonic(output);
    end
end

r.f1PhaseRad = angle(r.f1Complex);
r.f1vPhaseRad = angle(r.f1vComplex);
r.f1PhaseDeg = r.f1PhaseRad*180/pi;
r.f1vPhaseDeg = r.f1vPhaseRad*180/pi;
r.temporalPhaseDeg = (0:nTime-1)*360/nTime;
r.responseAuditIsDeterministic = true;
end


function amplitude = contrast_response(amplitude,c50)

amplitude = amplitude*100;
amplitude = (1/.909090909090)*amplitude./(c50+amplitude);

end


function [amplitude,coefficient] = first_harmonic(response)

transform = fft(response);
coefficient = 2*transform(2)/numel(transform);
amplitude = abs(coefficient);

end
