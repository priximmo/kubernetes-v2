FROM python:3.12

WORKDIR /app

RUN groupadd -r appuser && useradd -r -g appuser --no-create-home --shell /sbin/nologin appuser

COPY requirements.txt .
RUN pip install --upgrade pip && pip install --no-cache-dir -r requirements.txt

USER appuser


COPY hello.py /app
CMD ["python", "hello.py"]

