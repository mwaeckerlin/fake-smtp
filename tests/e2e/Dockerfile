# The SMTP client of the e2e stack; the test is copied in, no host directory
# is mounted. It runs as an unprivileged user.
FROM python:3.12-slim
RUN useradd --system --uid 10001 --no-create-home --shell /usr/sbin/nologin tester
WORKDIR /tests
COPY test_smtp.py .
ENV PYTHONDONTWRITEBYTECODE=1
USER tester
CMD ["python", "-u", "test_smtp.py"]
