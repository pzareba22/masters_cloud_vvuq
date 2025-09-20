module LambdaSim
using DifferentialEquations, Statistics, DelimitedFiles

    include("functions.jl")
    include("model.jl")
    include("constants.jl")

    function sim(values)
        Rsys, CsysA, CsysV, Rpul, CpulA, CpulV, rav, rmv, rtv, rpv, HT0, ELVmax, ELVmin, ERVmax, ERVmin, ELAmax, ELAmin, ERAmax, ERAmin, Pn, ka, fmin, fmax, tau_z, tau_p, fes_inf, fes_0, fes_min, kes, fev_0, fev_inf, fcs_0, kev, gain_ELV, tau_ELV, delay_ELV, gain_ERV, tau_ERV, delay_ERV, gain_Rsp, tau_Rsp, delay_Rsp, gain_HTs, tau_HTs, delay_HTs, gain_HTv, tau_HTv, delay_HTv, gain_Cv, tau_Cv, delay_Cv = values
        init_VsysV    = mcfp * CsysV                       # Initial STRESSED volume of systemic veins  
        t11           = 0
        initPressure  = [mcfp, mcfp, mcfp, mcfp, mcfp, mcfp, mcfp, mcfp, 100., 0., 0., 0., 0., 0., init_VLV, 0., mcfp * CsysV, init_V_tot_un, HT0, ELVmax, ERVmax, HT0, t11]

        #%% Solution
        h(p, t)   = ones(9)*100.0                                                  # Constant history of P(9) 
        p         = values
        tspan           = (0.0, 200.0);
        delay           = [delay_HTs, delay_Rsp, delay_ELV, delay_ERV, delay_HTv, delay_Cv]
        prob      = DDEProblem(model, initPressure, h, tspan, p; constant_lags = delay)
        x = LinRange(175,178,200)
        sol = solve(prob, MethodOfSteps(Tsit5()), reltol = 1e-6, abstol = 1e-6, saveat=x)
        outputs   = [maximum(sol[1, :]), minimum(sol[1, :]), maximum(sol[2, :]), minimum(sol[2, :]), maximum(sol[3, :]), minimum(sol[3, :]), maximum(sol[9, :]), minimum(sol[9, :]), maximum(sol[5, :]), minimum(sol[5, :]), maximum(sol[6, :]), minimum(sol[6, :]), maximum(sol[8, :]), minimum(sol[8, :]), (p[11] + mean(sol[5,:]) + mean(sol[8,:])),((maximum(sol[9,:]) - minimum(sol[9,:]))*(p[11] + mean(sol[10,:]) + mean(sol[14,:])))]   
        outputs
    end
    export sim

    function julia_main()::Cint
        args = parse.(Float64, ARGS)
        println(LambdaSim.sim(args))
        return 0
    end
end
