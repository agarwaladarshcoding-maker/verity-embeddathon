FROM python:3.12-slim
WORKDIR /srv
COPY proxy.py .
ENV VERITY_LOG=/data/model_calls.jsonl VERITY_CACHE_DIR=/data/cache PORT=8787
VOLUME /data
EXPOSE 8787
CMD ["python", "proxy.py"]
