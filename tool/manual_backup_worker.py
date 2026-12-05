"""Process a GitHub job, run the backup service, or handle one demo backup."""
import hashlib
import logging
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

import psycopg


def run_archive_tool(command, heartbeat):
    deadline = time.monotonic() + 7200
    with subprocess.Popen(command) as process:
        try:
            while True:
                remaining = deadline - time.monotonic()
                if remaining <= 0:
                    raise subprocess.TimeoutExpired(command, 7200)
                try:
                    code = process.wait(timeout=min(30, remaining))
                except subprocess.TimeoutExpired:
                    heartbeat()
                    continue
                if code:
                    raise subprocess.CalledProcessError(code, command)
                return
        finally:
            if process.poll() is None:
                process.kill()
                process.wait()


def archive(directory, job_id, heartbeat, storage):
    # The temporary file and final archive share a filesystem for atomic publication.
    with tempfile.NamedTemporaryFile(dir=directory, suffix=".part", delete=False) as tmp:
        partial = Path(tmp.name)
    try:
        run_archive_tool([
            "pg_dump", "--no-password", "--format=custom", "--no-owner", "--no-acl",
            "--schema=auth", "--schema=public", "--schema=private",
            "--file", str(partial),
        ], heartbeat)
        # Read the archive data, including compressed table contents.
        run_archive_tool(["pg_restore", "--file", os.devnull, str(partial)], heartbeat)
        if storage is not None:
            return storage.store(partial, job_id, run_archive_tool, heartbeat)
        with partial.open("rb") as stream:
            checksum = hashlib.file_digest(stream, "sha256").hexdigest()
        size = partial.stat().st_size
        if size == 0:
            raise ValueError("Empty PostgreSQL archive")
        # Never overwrite a previous recovery point if a database restore rewinds job IDs.
        os.link(partial, directory / f"backup-{job_id}.dump")
        return size, checksum, None
    finally:
        partial.unlink(missing_ok=True)


def process_job(directory, storage=None, expected_job_id=None):
    service = storage is not None
    with psycopg.connect(autocommit=True) as db:
        # Use a direct/session connection so a crash releases the advisory lock.
        if not db.execute("select pg_try_advisory_lock(732604019)").fetchone()[0]:
            return

        last_heartbeat = float("-inf")

        def heartbeat():
            nonlocal last_heartbeat
            current_time = time.monotonic()
            if service and current_time - last_heartbeat >= 25:
                db.execute("update private.backup_schedule set worker_seen_at=now() where singleton")
                last_heartbeat = current_time

        heartbeat()
        if expected_job_id is None:
            db.execute("""update private.manual_backup_jobs set status='failed',
                          finished_at=now(),failure_code='interrupted'
                          where status='running' and (%s or scheduled_for is null)""", (service,))
        job = db.execute("""update private.manual_backup_jobs set status='running',
                            started_at=now()
                            where status='queued' and (%s or scheduled_for is null)
                            and id = coalesce(%s::bigint, id)
                            returning id""", (service, expected_job_id)).fetchone()
        if job is None:
            return
        try:
            size, checksum, key = archive(directory, job[0], heartbeat, storage)
            db.execute("""update private.manual_backup_jobs set status='completed',
                          finished_at=now(),bytes=%s,sha256=%s,archive_key=%s where id=%s""",
                       (size, checksum, key, job[0]))
        except Exception:
            db.execute("""update private.manual_backup_jobs set status='failed',
                          finished_at=now(),failure_code='archive_failed'
                          where id=%s and status='running'""", (job[0],))
            raise


def main():
    for name in ("PGHOST", "PGDATABASE", "PGUSER", "BACKUP_DIRECTORY"):
        if not os.environ.get(name):
            raise SystemExit(f"Missing {name}")
    directory = Path(os.environ["BACKUP_DIRECTORY"])
    if not directory.is_absolute() or not directory.is_dir():
        raise SystemExit("BACKUP_DIRECTORY must be an existing absolute directory")
    os.umask(0o077)
    arguments = sys.argv[1:]
    if not arguments:
        process_job(directory)
        return
    job_id = None
    if len(arguments) == 2 and arguments[0] == "--job":
        job_id = int(arguments[1])
        if not 0 < job_id < 2**63:
            raise SystemExit("Invalid backup job ID")
    elif arguments != ["--serve"]:
        raise SystemExit("Usage: manual_backup_worker.py [--serve | --job ID]")
    with tempfile.TemporaryFile(dir=directory):
        pass
    subprocess.run(["pg_dump", "--version"], check=True)
    subprocess.run(["pg_restore", "--version"], check=True)
    subprocess.run(["age", "--version"], check=True)
    from backup_r2_storage import R2BackupStorage

    storage = R2BackupStorage()
    if job_id is not None:
        storage.check_access()
        process_job(directory, storage, expected_job_id=job_id)
        return
    while True:
        try:
            storage.check_access()
            process_job(directory, storage)
        except Exception:
            logging.exception("Backup worker iteration failed")
        time.sleep(30)


if __name__ == "__main__":
    main()
