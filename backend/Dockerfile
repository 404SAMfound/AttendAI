FROM python:3.12-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    cmake build-essential git \
    libopenblas-dev libjpeg-dev libpng-dev libx11-dev && \
    rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

FROM python:3.12-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    libglib2.0-0 libsm6 libxext6 libxrender-dev libgomp1 \
    libopenblas0 libjpeg62-turbo libpng16-16 && \
    rm -rf /var/lib/apt/lists/*

COPY --from=builder /usr/local /usr/local

WORKDIR /app
COPY main.py face_utils.py ./

EXPOSE 8080

CMD ["sh", "-c", "uvicorn main:app --host 0.0.0.0 --port ${PORT:-8080}"]
