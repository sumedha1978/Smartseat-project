#!/bin/bash
# PostgreSQL backup automation script

# === CONFIGURATION ===
CONTAINER_NAME="postgres"                     # Docker container name
DB_NAME="smartseat"                           # From postgres.env
DB_USER="admin"                               # From postgres.env
DB_PASS="admin@123#!"                         # From postgres.env
TMP_DIR="/tmp/db_backups"                     # Temporary staging
DATE=$(date +'%Y-%m-%d_%H-%M-%S')
BACKUP_FILE="${TMP_DIR}/${DB_NAME}_${DATE}.sql.gz"
S3_BUCKET="s3://smartseat-bucket-92915"       # Your bucket in ap-south-1 (Mumbai)
LOG_FILE="/var/log/db_backup.log"

# === EXECUTION ===
mkdir -p $TMP_DIR

echo "[$(date)] Starting backup..." >> $LOG_FILE

# Dump DB from container and compress
docker exec -e PGPASSWORD=$DB_PASS $CONTAINER_NAME \
  pg_dump -U $DB_USER $DB_NAME | gzip > $BACKUP_FILE

if [ $? -eq 0 ]; then
    echo "[$(date)] Backup successful: $BACKUP_FILE" >> $LOG_FILE
    # Upload to S3
    aws s3 cp $BACKUP_FILE $S3_BUCKET/ --storage-class STANDARD_IA --region ap-south-1
    if [ $? -eq 0 ]; then
        echo "[$(date)] Upload successful to $S3_BUCKET" >> $LOG_FILE
        rm -f $BACKUP_FILE   # cleanup after upload
    else
        echo "[$(date)] Upload FAILED, keeping local copy" >> $LOG_FILE
    fi
else
    echo "[$(date)] Backup FAILED" >> $LOG_FILE
fi

# Safety net: purge tmp files older than 1 day
find $TMP_DIR -type f -mtime +1 -name "*.sql.gz" -exec rm {} \;
