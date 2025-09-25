# Stage 1: builder - build capytaine into a venv
FROM python:3.12-slim AS builder

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential gfortran git pkg-config wget curl \
    libblas-dev liblapack-dev libopenmpi-dev locales \
    meson ninja-build && rm -rf /var/lib/apt/lists/*

# set locale to UTF-8
RUN sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen && locale-gen
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

# create venv
ENV VENV_PATH=/opt/venv
RUN python -m venv $VENV_PATH
ENV PATH="$VENV_PATH/bin:$PATH"

# install pip + deps
RUN pip install --default-timeout=100 --retries=10 --upgrade pip setuptools wheel
RUN pip install "numpy<2.0,>=1.26" meson ninja charset_normalizer grpcio grpcio-tools

# copy project
WORKDIR /src
COPY capytaine /src/capytaine
COPY worker /src/worker
COPY proto /src/proto

# build capytaine
WORKDIR /src/capytaine
ENV CC=gcc
ENV FC=gfortran
RUN meson setup /tmp/build --prefix="$VENV_PATH" -Dbuildtype=release \
    && ninja -C /tmp/build \
    && ninja -C /tmp/build install

# generate gRPC python stubs
WORKDIR /src/proto
RUN python -m grpc_tools.protoc -I. --python_out=/src/worker --grpc_python_out=/src/worker testworker.proto

# install worker deps
WORKDIR /src/worker
RUN pip install -r requirements.txt

# Stage 2: runtime image
FROM python:3.12-slim
ENV VENV_PATH=/opt/venv
COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:${PATH}"

COPY --from=builder /src/worker /app/worker
WORKDIR /app/worker

EXPOSE 50051
CMD ["python", "-u", "server.py"]

