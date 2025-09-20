
#%% Functions
# Valve function
function heartValve(pressureDifference, valveResistance)
    q           = (pressureDifference./valveResistance)     .* (pressureDifference >  0.0) +
    (pressureDifference/1000.0/valveResistance)  .* (pressureDifference <= 0.0);
    return q
end

# Elastance function
function ShiCosineElastance(t, tauinit, tauESvalue, tauSSvalue, ELVmaxValue, ELVminValue, heartRate)

    tauValue    = t * heartRate / 60.0;
    tauESvalue = tauESvalue * 60.0/heartRate;
    tauSSvalue = tauSSvalue * 60.0/heartRate;
    tauinit = tauinit * 60.0/heartRate;

    e           = 0.0* (tauValue >= 0.0)*(tauValue < tauinit)   +   (1.0-cos((pi*(tauValue-tauinit))/(tauESvalue-tauinit)))*(tauValue >= tauinit)*(tauValue <= tauESvalue)  +  (1.0+cos(pi*(tauValue-tauESvalue)/(tauSSvalue-tauESvalue)))*(tauValue > tauESvalue)*(tauValue <= tauSSvalue) +   0.0*(tauValue > tauSSvalue);
    e1          = 0.5 * (ELVmaxValue - ELVminValue) * e + ELVminValue;   
    dedtau      = 0.0 * (tauValue >= 0.0)*(tauValue < tauinit)  +   sin(pi*(tauValue-tauinit)/(tauESvalue-tauinit)) * pi/(tauESvalue-tauinit)*(tauValue >= tauinit)*(tauValue <= tauESvalue)    +   sin(pi*(tauESvalue-tauValue)/(tauESvalue-tauSSvalue))*pi/(tauESvalue-tauSSvalue)*(tauValue > tauESvalue)*(tauValue <= tauSSvalue)    +   0.0*(tauValue > tauSSvalue);
    dedt1       = 0.5 * (ELVmaxValue - ELVminValue) * dedtau * heartRate / 60.0 / 1.0;
    return e1, dedt1
end

# Heaviside function
heaviside(x::AbstractFloat) = ifelse(x < 0.0, zero(x), ifelse(x > 0.0, one(x), oftype(x,0.5)))
