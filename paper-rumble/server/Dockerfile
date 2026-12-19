FROM python:3.12-slim
WORKDIR /opt/paper-rumble
ENV PYTHONDONTWRITEBYTECODE=1
COPY relay.py healthcheck.py ./
USER 65534:65534
EXPOSE 36143/tcp
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 CMD ["python", "healthcheck.py"]
ENTRYPOINT ["python", "-u", "relay.py"]
