# Model function
function model(dPdt:: Vector, P:: Vector, h, p, t)
    # unpack parameter vector 
    Rsys, CsysA, CsysV, Rpul, CpulA, CpulV, rav, rmv, rtv, rpv, HT0, ELVmax, ELVmin, ERVmax, ERVmin, ELAmax, ELAmin, ERAmax, ERAmin, Pn, ka, fmin, fmax, tau_z, tau_p, fes_inf, fes_0, fes_min, kes, fev_0, fev_inf, fcs_0, kev, gain_ELV, tau_ELV, delay_ELV, gain_ERV, tau_ERV, delay_ERV, gain_Rsp, tau_Rsp, delay_Rsp, gain_HTs, tau_HTs, delay_HTs, gain_HTv, tau_HTv, delay_HTv, gain_Cv, tau_Cv, delay_Cv =p
    # initialise / update regulation 
    # Venous regulation applied in the dynamics
    # Venous capacitance assumed constant and unregulated volume is adjusted through regulation
    RspSET          = Rsys   + P[11]*REGswitch;
    offsetHT = P[19]-HT0
    offsetELV = P[20]-ELVmax
    offsetERV = P[21] - ERVmax
    if (t-P[22]) > 0.0                                                      # if simulation reaches the end of the beat, change the value of heart period, elastance, systemic resistance
        P[23]             = t;
        P[22]      = P[22] + P[19]                                           # ... and change the time of next end of the beat because of the heart period adjustment
    end

    # delays taken from Ursino 1998 :: hard coded 
    histHTs=h(p, t-2.0)[9]
    histRsp=h(p, t-2.0)[9]
    histCv =h(p, t-5.0)[9]
    histELV=h(p, t-2.0)[9]
    histERV=h(p, t-2.0)[9]
    histHTv=h(p, t-0.2)[9]
    
    ElocalLV, dEdtlocalLV    = ShiCosineElastance(t-P[23], tauinitLV, tauS1LV, tauS2LV, P[20], ELVmin, 60/P[19])         # elastance calculations - LV
    ElocalRV, dEdtlocalRV    = ShiCosineElastance(t-P[23], tauinitRV, tauS1RV, tauS2RV, P[21], ERVmin, 60/P[19])         # elastance calculations - LV
    ElocalRA, dEdtlocalRA    = ShiCosineElastance(t-P[23], tauinitRA, tauS1RA, tauS2RA, ERAmax,    ERAmin, 60/P[19])         # elastance calculations - LV
    ElocalLA, dEdtlocalLA    = ShiCosineElastance(t-P[23], tauinitLA, tauS1LA, tauS2LA, ELAmax,    ELAmin, 60/P[19])         # elastance calculations - LV
    
    # new variables for pressures in the system, to make the set of ODE more clear
    iAV                      = heartValve(P[1]-P[2]  ,rav);                                                                         # flow through aortic valve
    iMV                      = heartValve(P[8]-P[1]  ,rmv);                                                                         # flow through mitral valve
    iTV                      = heartValve(P[4]-P[5]  ,rtv);
    iPV                      = heartValve(P[5]-P[6]  ,rpv);

    # Ursino : afferent spiking 
    fcsSymHT        = (fmin + fmax * exp((histHTs-Pn)/ka)) / (1.0 + exp((histHTs-Pn)/ka));
    fcsSymRsp       = (fmin + fmax * exp((histRsp-Pn)/ka)) / (1.0 + exp((histRsp-Pn)/ka));
    fcsSymCv        = (fmin + fmax * exp((histCv -Pn)/ka)) / (1.0 + exp((histCv -Pn)/ka));
    fcsSymELV       = (fmin + fmax * exp((histELV-Pn)/ka)) / (1.0 + exp((histELV-Pn)/ka));
    fcsSymERV       = (fmin + fmax * exp((histERV-Pn)/ka)) / (1.0 + exp((histERV-Pn)/ka));
    fcsVagHT        = (fmin + fmax * exp((histHTv-Pn)/ka)) / (1.0 + exp((histHTv-Pn)/ka));
    # Ursino: efferent sympathetic frequency calculation
    fesSymHT        = fes_inf   + (fes_0 - fes_inf) .*  exp(-kes*fcsSymHT );
    fesSymRsp       = fes_inf   + (fes_0 - fes_inf) .*  exp(-kes*fcsSymRsp);
    fesSymCv        = fes_inf   + (fes_0 - fes_inf) .*  exp(-kes*fcsSymCv );
    fesSymELV       = fes_inf   + (fes_0 - fes_inf) .*  exp(-kes*fcsSymELV);
    fesSymERV       = fes_inf   + (fes_0 - fes_inf) .*  exp(-kes*fcsSymERV);
    # Ursino: efferent parasympathetic (vagal) frequency calculation
    fevPsymHT       = (fev_0 + fev_inf .* exp((fcsVagHT-fcs_0)/kev))./(1.0+exp((fcsVagHT-fcs_0)/kev));
  
    # Effector control inputs                                                        
    sigma1          = gain_HTs    *   log(fesSymHT   - fes_min + 1.0)    *   heaviside(fesSymHT  - fes_min);
    sigma2          = gain_Rsp    *   log(fesSymRsp  - fes_min + 1.0)    *   heaviside(fesSymRsp - fes_min);
    sigma3          = gain_ELV    *   log(fesSymELV  - fes_min + 1.0)    *   heaviside(fesSymELV - fes_min);
    sigma4          = gain_ERV    *   log(fesSymERV  - fes_min + 1.0)    *   heaviside(fesSymERV - fes_min);
    sigma5          = gain_HTv    *   fevPsymHT; 
    sigma6          = gain_Cv     *   log(fesSymCv   - fes_min + 1.0)    *   heaviside(fesSymCv  - fes_min);
        
    Q1              = iAV;
    Q2              = 1.0/RspSET * P[2] - 1.0/RspSET * P[3] - Q1;
    Q4              = iTV;
    Q5              = iPV;
    Q6              = 1.0/Rpul    * P[6] - 1.0/Rpul  * P[7] - Q5;
    Q8              = iMV;
    #print(hpdifference)
    #print(" ")

    # Mechanical 
    dPdt[1]        = ElocalLV * (Q8 - Q1) + dEdtlocalLV * P[1] / ElocalLV;
    dPdt[2]        = -1.0/CsysA/RspSET * P[2] + 1.0/CsysA/RspSET * P[3] + 1.0/CsysA * Q1;
    dPdt[16]       = (-P[16] + sigma6)/tau_Cv;                          # unstressed volume PERTURBATION  
    dPdt[4]        = - ElocalRA/(1.0 + CsysV*ElocalRA) * dPdt[16] + dEdtlocalRA * P[4] / (ElocalRA * (1.0 + CsysV*ElocalRA)) + ElocalRA / (1.0 + CsysV*ElocalRA) * (Q1 + Q2 - Q4)
    dPdt[3]        = dPdt[4];
    dPdt[5]        = ElocalRV * (Q4 - Q5) + dEdtlocalRV * P[5] / ElocalRV;
    dPdt[6]        = -1.0/CpulA/Rpul * P[6] + 1.0/CpulA/Rpul * P[7] + 1.0/CpulA * Q5;
    dPdt[8]        = dEdtlocalLA * P[8] / (ElocalLA * (1.0 + CpulV*ElocalLA)) + ElocalLA / (1.0 + CpulV*ElocalLA) * (Q5 + Q6 - Q8);
    dPdt[7]        = dPdt[8];
    # Regulation 
    dPdt[9]        = (-P[9] + P[2] + tau_z*dPdt[2])/tau_p;     
    dPdt[10]       = (-P[10] + sigma1)/tau_HTs;                                      
    dPdt[11]       = (-P[11] + sigma2)/tau_Rsp;                                      
    dPdt[12]       = (-P[12] + sigma3)/tau_ELV;           
    dPdt[13]       = (-P[13] + sigma4)/tau_ERV;                             
    dPdt[14]       = (-P[14] + sigma5)/tau_HTv;
    dPdt[15]       = iMV-iAV;                                           # LV volume 
    dPdt[17]       = Q1 + Q2 - Q4 - dPdt[16];                           # stressed volume of systemic veins
    dPdt[18]       = dPdt[16];                                          # unstressed volume of whole system 
    σ = 0.001#0.0005#10^(-2)
    dPdt[19]       = exp(-((t-P[23])^(2))/(2*σ^2))*(P[14]+P[10]- offsetHT)*sqrt(1.0/(2.0*π))*1.0/σ 
    dPdt[20]       = exp(-((t-P[23])^(2))/(2*σ^2))*(P[12]- offsetELV)*sqrt(1.0/(2.0*π))*1.0/σ 
    dPdt[21]       = exp(-((t-P[23])^(2))/(2*σ^2))*(P[13]- offsetERV)*sqrt(1.0/(2.0*π))*1.0/σ 
end