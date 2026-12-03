FROM python:3.11-slim
WORKDIR /code
RUN apt-get update && apt-get install -y --no-install-recommends build-essential libsndfile1 ffmpeg libgl1 libglib2.0-0 && rm -rf /var/lib/apt/lists/*
COPY pyproject.toml alembic.ini .
RUN pip install --no-cache-dir .
COPY ./alembic /code/alembic
COPY ./app /code/app
COPY ./frontend /code/frontend
RUN mkdir -p /code/InternalStorage /data/AppMediaStorage
EXPOSE 8000
CMD ["sh", "-c", "alembic upgrade head && uvicorn app.main:app --host 0.0.0.0 --port 8000"]