import sys
import easyvvuq as uq
import chaospy as cp
from matplotlib import pyplot as plt

from cloudvvuq.headless_easy_executor import HeadlessEasyExecutor

from sqlalchemy import event, Engine

lambda_url = "https://27w2a4pihampeu7gspos2r3ic40yexjz.lambda-url.eu-central-1.on.aws/"
db_url =  sys.argv[1] if len(sys.argv) > 1 else ""
db_connection_string =  f"mysql+pymysql://admin:admin_123@{db_url}/cloud_vvuq"
app_name = "bubabiba_tube_deflection"

params = {
    "Rsys": {"type": "float", "default": 1.4967},
    "CsysA": {"type": "float", "default": 1.017},
    "CsysV": {"type": "float", "default": 18.45},
    "Rpul": {"type": "float", "default": 0.27},
    "CpulA": {"type": "float", "default": 4.05},
    "CpulV": {"type": "float", "default": 18.45},
    "rav": {"type": "float", "default": 0.00225},
    "rmv": {"type": "float", "default": 0.00225},
    "rtv": {"type": "float", "default": 0.00225},
    "rpv": {"type": "float", "default": 0.00225},
    "HT0": {"type": "float", "default": 0.522},
    "ELVmax": {"type": "float", "default": 1.8},
    "ELVmin": {"type": "float", "default": 0.054},
    "ERVmax": {"type": "float", "default": 1.575},
    "ERVmin": {"type": "float", "default": 0.135},
    "ELAmax": {"type": "float", "default": 0.225},
    "ELAmin": {"type": "float", "default": 0.135},
    "ERAmax": {"type": "float", "default": 0.225},
    "ERAmin": {"type": "float", "default": 0.135},
    "Pn": {"type": "float", "default": 82.8},
    "ka": {"type": "float", "default": 10.582},
    "fmin": {"type": "float", "default": 2.268},
    "fmax": {"type": "float", "default": 43.002},
    "tau_z": {"type": "float", "default": 5.733},
    "tau_p": {"type": "float", "default": 1.8684},
    "fes_inf": {"type": "float", "default": 1.89},
    "fes_0": {"type": "float", "default": 14.499},
    "fes_min": {"type": "float", "default": 2.394},
    "kes": {"type": "float", "default": 0.06075},
    "fev_0": {"type": "float", "default": 2.88},
    "fev_inf": {"type": "float", "default": 5.67},
    "fcs_0": {"type": "float", "default": 22.5},
    "kev": {"type": "float", "default": 6.354},
    "gain_ELV": {"type": "float", "default": 0.4275},
    "tau_ELV": {"type": "float", "default": 7.2},
    "delay_ELV": {"type": "float", "default": 1.8},
    "gain_ERV": {"type": "float", "default": 0.2538},
    "tau_ERV": {"type": "float", "default": 7.2},
    "delay_ERV": {"type": "float", "default": 1.8},
    "gain_Rsp": {"type": "float", "default": 0.6255},
    "tau_Rsp": {"type": "float", "default": 5.4},
    "delay_Rsp": {"type": "float", "default": 1.8},
    "gain_HTs": {"type": "float", "default": -0.143},
    "tau_HTs": {"type": "float", "default": 1.8},
    "delay_HTs": {"type": "float", "default": 18.0},
    "gain_HTv": {"type": "float", "default": 0.081},
    "tau_HTv": {"type": "float", "default": 1.35},
    "delay_HTv": {"type": "float", "default": 0.18},
    "gain_Cv": {"type": "float", "default": -218.9},
    "tau_Cv": {"type": "float", "default": 18.0},
    "delay_Cv": {"type": "float", "default": 4.5},
}

vary = {
    "Rsys": cp.Normal(1.4967, 0.1),
    "CsysA": cp.Normal(1.017, 0.1),
    "CsysV": cp.Normal(18.45, 0.1),
    # "Rpul": cp.Normal(0.27, 0.1),
    # "CpulA": cp.Normal(4.05, 0.1),
    # "CpulV": cp.Normal(18.45, 0.1),
    # "rav": cp.Normal(0.00225, 0.1),
    # "rmv": cp.Normal(0.00225, 0.1),
    # "rtv": cp.Normal(0.00225, 0.1),
    # "rpv": cp.Normal(0.00225, 0.1),
    # "HT0": cp.Normal(0.522, 0.1),
    # "ELVmax": cp.Normal(1.8, 0.1),
    # "ELVmin": cp.Normal(0.054, 0.1),
    # "ERVmax": cp.Normal(1.575, 0.1),
    # "ERVmin": cp.Normal(0.135, 0.1),
    # "ELAmax": cp.Normal(0.225, 0.1),
    # "ELAmin": cp.Normal(0.135, 0.1),
    # "ERAmax": cp.Normal(0.225, 0.1),
    # "ERAmin": cp.Normal(0.135, 0.1),
    # "Pn": cp.Normal(82.8, 0.1),
    # "ka": cp.Normal(10.582, 0.1),
    # "fmin": cp.Normal(2.268, 0.1),
    # "fmax": cp.Normal(43.002, 0.1),
    # "tau_z": cp.Normal(5.733, 0.1),
    # "tau_p": cp.Normal(1.8684, 0.1),
    # "fes_inf": cp.Normal(1.89, 0.1),
    # "fes_0": cp.Normal(14.499, 0.1),
    # "fes_min": cp.Normal(2.394, 0.1),
    # "kes": cp.Normal(0.06075, 0.1),
    # "fev_0": cp.Normal(2.88, 0.1),
    # "fev_inf": cp.Normal(5.67, 0.1),
    # "fcs_0": cp.Normal(22.5, 0.1),
    # "kev": cp.Normal(6.354, 0.1),
    # "gain_ELV": cp.Normal(0.4275, 0.1),
    # "tau_ELV": cp.Normal(7.2, 0.1),
    # "delay_ELV": cp.Normal(1.8, 0.1),
    # "gain_ERV": cp.Normal(0.2538, 0.1),
    # "tau_ERV": cp.Normal(7.2, 0.1),
    # "delay_ERV": cp.Normal(1.8, 0.1),
    # "gain_Rsp": cp.Normal(0.6255, 0.1),
    # "tau_Rsp": cp.Normal(5.4, 0.1),
    # "delay_Rsp": cp.Normal(1.8, 0.1),
    # "gain_HTs": cp.Normal(-0.143, 0.1),
    # "tau_HTs": cp.Normal(1.8, 0.1),
    # "delay_HTs": cp.Normal(18.0, 0.1),
    # "gain_HTv": cp.Normal(0.081, 0.1),
    # "tau_HTv": cp.Normal(1.35, 0.1),
    # "delay_HTv": cp.Normal(0.18, 0.1),
    # "gain_Cv": cp.Normal(-218.9, 0.1),
    # "tau_Cv": cp.Normal(18.0, 0.1),
    # "delay_Cv": cp.Normal(4.5, 0.1),
}


sampler = uq.sampling.SCSampler(vary=vary, polynomial_order=3)

executor = HeadlessEasyExecutor(lambda_url)
executor.set_sampler(sampler, params)
samples = executor.draw_samples()

campaign = executor.create_campaign(app_name, db_url=db_connection_string) # This will set up the db


lambda_params = {
        "run_name": "run_1",
        "app": campaign.get_active_app()['id'],
        "run_dir": campaign.get_campaign_runs_dir(), 
        "campaign": campaign.campaign_id,
        "sampler": sampler.sampler_id,
        "db_url": db_url,
        }

executor.run(samples, max_load=100, cloud_provider="aws", lambda_params=lambda_params) # outputs should be saved to RDS by Lambdas

campaign.apply_analysis(
        uq.analysis.SCAnalysis(
            sampler=campaign.get_active_sampler(),
            qoi_cols=["g1", 'g2', 'g3'],
            )
        )

results = campaign.get_last_analysis()

plt.axis('off')

results.plot_sobols_treemap('g1', figsize=(10, 10), filename="plots/result_g1.png")
results.plot_sobols_treemap('g2', figsize=(10, 10), filename="plots/result_g2.png")
results.plot_sobols_treemap('g3', figsize=(10, 10), filename="plots/result_g3.png")

