FROM apache/airflow:3.3.2-python3.12

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt && pip check

WORKDIR /opt/social-dv
ENV PYTHONPATH=/opt/social-dv/src
COPY --chown=airflow:root . .
RUN mkdir -p /opt/airflow \
    && printf '{"admin":"admin"}\n' > /opt/airflow/simple_auth_passwords.json
