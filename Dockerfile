FROM python:3.14.11-alpine3.25

WORKDIR /app


ENV UV_NO_CACHE=1 \
    PIP_NO_CACHE_DIR=1

RUN pip install uv==0.9.7


COPY pyproject.toml uv.lock .python-version ./
RUN uv sync --locked --no-dev

COPY . .

EXPOSE 8000
CMD ["uv", "run", "--no-sync", "fastapi", "run"]
