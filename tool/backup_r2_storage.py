"""Encrypt and verify PostgreSQL archives in a private, dedicated R2 bucket."""
from contextlib import closing
from datetime import datetime, timezone
import hashlib
import os
from pathlib import Path
import re
import tempfile
from uuid import uuid4

import boto3
from boto3.s3.transfer import TransferConfig
from botocore.config import Config


class R2BackupStorage:
    def __init__(self):
        self.bucket = os.environ["BACKUP_R2_BUCKET"]
        self.project = os.environ["BACKUP_PROJECT_REF"]
        self.recipient = os.environ["BACKUP_AGE_RECIPIENT"]
        account = os.environ["BACKUP_R2_ACCOUNT_ID"]
        if not re.fullmatch(r"[a-f0-9]{32}", account):
            raise ValueError("Invalid R2 account ID")
        if not re.fullmatch(r"[a-z0-9]{20}", self.project):
            raise ValueError("Invalid Supabase project reference")
        if not re.fullmatch(r"age1[0-9a-z]{58}", self.recipient):
            raise ValueError("Expected an age encryption public key")
        if self.bucket != "giaohang-db-backups":
            raise ValueError("Expected the dedicated GiaoHang database backup bucket")
        self.client = boto3.client(
            "s3",
            endpoint_url=f"https://{account}.r2.cloudflarestorage.com",
            aws_access_key_id=os.environ["BACKUP_R2_ACCESS_KEY_ID"],
            aws_secret_access_key=os.environ["BACKUP_R2_SECRET_ACCESS_KEY"],
            region_name="auto",
            config=Config(connect_timeout=10, read_timeout=30,
                          request_checksum_calculation="when_required",
                          response_checksum_validation="when_required"),
        )

    def check_access(self):
        self.client.list_objects_v2(Bucket=self.bucket, MaxKeys=1)

    def store(self, source, job_id, run_tool, heartbeat):
        now = datetime.now(timezone.utc)
        key = f"postgresql/{self.project}/{now:%Y/%m/%Y%m%dT%H%M%SZ}-backup-{job_id}-{uuid4().hex}.dump.age"
        with tempfile.TemporaryDirectory(dir=source.parent) as scratch:
            encrypted = Path(scratch) / "archive.dump.age"
            run_tool(["age", "--recipient", self.recipient, "--output", str(encrypted), str(source)], heartbeat)
            with encrypted.open("rb") as stream:
                sha256 = hashlib.file_digest(stream, "sha256").hexdigest()
            size = encrypted.stat().st_size
            if size == 0:
                raise ValueError("Empty encrypted archive")
            heartbeat()
            self.client.upload_file(
                str(encrypted), self.bucket, key,
                ExtraArgs={"ContentType": "application/octet-stream",
                           "Metadata": {"sha256": sha256}},
                Config=TransferConfig(use_threads=False),
                Callback=lambda _: heartbeat(),
            )
            response = self.client.get_object(Bucket=self.bucket, Key=key)
            digest = hashlib.sha256()
            with closing(response["Body"]) as stream:
                for chunk in stream.iter_chunks(1024 * 1024):
                    digest.update(chunk)
                    heartbeat()
            if response["ContentLength"] != size or digest.hexdigest() != sha256:
                raise ValueError("R2 archive verification failed")
            return size, sha256, key
