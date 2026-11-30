# The SMTP client of the e2e stack; the test is copied in, no host directory
# is mounted.
FROM python:3.12-slim
WORKDIR /tests
COPY test_smtp.py .
CMD ["python", "-u", "test_smtp.py"]
