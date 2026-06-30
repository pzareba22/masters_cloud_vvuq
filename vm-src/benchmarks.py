import subprocess

batch_sizes = [10, 50, 100, 150, 200, 250, 300, 350, 400, 450, 500, 550, 600]

for batch_size in batch_sizes:
    for _ in range(10):
        subprocess.run([
            "mysql",
            "-h", "mysql-rds-proxy.proxy-cl802e8iivfp.eu-central-1.rds.amazonaws.com",
            "-P", "3306",
            "-u", "admin",
            "-padmin_123",
            "-e", "DROP DATABASE IF EXISTS cloud_vvuq; CREATE DATABASE cloud_vvuq;"
            ])
        subprocess.run(["python3", "julia_test.py"])
        pass
