FROM julia:1.9 AS builder

WORKDIR /lambda_src/

RUN apt update && apt install gcc g++ -y
COPY ./lambda_src/src/ /lambda_src/src

RUN ls -R /lambda_src

RUN julia -e 'using Pkg; \
    Pkg.activate("./src"); \
    Pkg.add("DifferentialEquations"); \
    Pkg.add("PackageCompiler"); \
    using PackageCompiler; \
    create_app("./src", "compiled_app")'

FROM public.ecr.aws/lambda/python:3.12

COPY --from=builder /lambda_src/compiled_app ./julia_src/

COPY ./lambda_src/requirements.txt ${LAMBDA_TASK_ROOT}
RUN dnf install gcc -y
RUN python -m pip install -r requirements.txt

COPY /EasyVVUQ/src/easyvvuq ${LAMBDA_TASK_ROOT}/easyvvuq
COPY lambda_src/lambda_handler.py ${LAMBDA_TASK_ROOT}

RUN export SETUPTOOLS_SCM_PRETEND_VERSION=0.0.0

CMD ["lambda_handler.lambda_handler"]
