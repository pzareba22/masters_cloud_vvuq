import subprocess
import sqlalchemy
import json
from easyvvuq.db.sql import RunTable
from sqlalchemy.orm import sessionmaker
from easyvvuq.constants import Status

engine = None
SessionLocal = None

def get_engine_and_sessionmaker(db_url: str):
    global engine, SessionLocal
    if engine is None:
        engine = sqlalchemy.create_engine(db_url, pool_pre_ping=True)
        SessionLocal = sessionmaker(bind=engine)
    return SessionLocal

def lambda_handler(event, context):

    print("event gotten:")
    print(event)

    try:
        body = json.loads(event.get("body"))
    except json.JSONDecodeError:
        return {
            "statusCode": 400,
            "body": json.dumps({"error": "Invalid JSON"})
        }   


    input_data = body.get("input_data")

    # DB entity params
    run_name = str(body.get("run_name"))
    app = str(body.get("app"))
    run_dir = str(body.get("run_dir"))
    campaign = str(body.get("campaign"))
    sampler = str(body.get("sampler"))

    # DB conneciton params
    db_url = f"mysql+pymysql://admin:admin_123@{body['db_url']}/cloud_vvuq"

    # TODO validate request

    process_args = [str(v) for v in input_data.values()]
    process = subprocess.Popen(
        ["./julia_src/bin/LambdaSim"] + process_args,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    
    stdout, stderr = process.communicate()

    if process.returncode != 0:
        return {"error": stderr.decode()}
    
    result = stdout.decode().strip()
    print(f"CALCULATED RESULT: {result}")

    # DB saving stuff
    Session = get_engine_and_sessionmaker(db_url)
    session = Session()

    row = RunTable(
            run_name=run_name,
            app = app,
            params = json.dumps(input_data),
            run_dir = run_dir,
            campaign = campaign,
            sampler = sampler,
            status = Status.COLLATED,
            result = result,
    )
    session.add(row)
    session.commit()

    print(f"SAVED DATA TO RDS")
    return {
        "statusCode": 200,
        "body": result,
        "isBase64Encoded": False
    }   

