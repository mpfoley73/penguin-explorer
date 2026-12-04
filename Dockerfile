FROM python:3.13.7-slim

WORKDIR /app

COPY requirements.txt .

RUN python -m pip install --no-cache-dir -r requirements.txt

COPY app.py .

ENV PENGUIN_MODEL_BOARD=/data/model

EXPOSE 8080

CMD ["python", "-c", "from app import api; api.run(host='0.0.0.0', port=8080)"]
