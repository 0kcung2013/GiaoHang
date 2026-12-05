FROM postgres:17-bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends age ca-certificates python3-venv \
    && rm -rf /var/lib/apt/lists/* \
    && python3 -m venv /opt/backup/venv \
    && /opt/backup/venv/bin/pip install --no-cache-dir 'psycopg[binary]==3.3.9' 'boto3==1.44.17' \
    && install -d -o postgres -g postgres -m 0700 /backup-scratch

COPY manual_backup_worker.py backup_r2_storage.py supabase-backup-ca.pem /opt/backup/
ENV BACKUP_DIRECTORY=/backup-scratch \
    PGSSLMODE=verify-full \
    PGSSLROOTCERT=/opt/backup/supabase-backup-ca.pem \
    PGCONNECT_TIMEOUT=15 \
    PGAPPNAME=giaohang-backup
USER postgres
ENTRYPOINT ["/opt/backup/venv/bin/python", "/opt/backup/manual_backup_worker.py"]
CMD ["--serve"]
