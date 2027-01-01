#!/usr/bin/env bash
set -euo pipefail
export PATH=$PATH:/usr/local/bin/:/usr/bin

metadata() {
  curl -fsS --noproxy '*' --connect-timeout 5 --max-time 15 \
    -H 'Metadata-Flavor: Google' "http://metadata.google.internal/computeMetadata/v1/instance/$1"
}

disk=$(metadata disks/0/device-name)
zone=$(metadata zone)
zone=${zone##*/}
[[ $disk =~ ^[a-z][a-z0-9-]*$ && $zone =~ ^[a-z][a-z0-9-]*$ ]] || exit 1
project=$(curl -fsS --noproxy '*' --connect-timeout 5 --max-time 15 -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/project/project-id)
[[ $project =~ ^[a-z][a-z0-9-]{4,28}[a-z0-9]$ ]] || exit 1
compute() { gcloud compute "$@" --project "$project"; }
# A device name can be a custom attachment alias. Resolve the backing disk
# from this instance, and fail closed on an unexpected type or location.
vm=$(metadata name)
[[ $vm =~ ^[a-z][a-z0-9-]*$ ]] || exit 1
source_uri=$(compute instances describe "$vm" --zone "$zone" --flatten='disks[]' --filter="disks.deviceName=$disk" --format='value(disks.source)')
[[ $source_uri == */projects/"$project"/zones/"$zone"/disks/* && $source_uri != *$'\n'* ]] || exit 1
disk=${source_uri##*/}
[[ $disk =~ ^[a-z][a-z0-9-]*$ ]] || exit 1
disk_id=$(compute disks describe "$disk" --zone "$zone" --format='value(id)')
[[ $disk_id =~ ^[0-9]+$ ]] || exit 1
name="${disk:0:48}-$(date -u +%Y%m%d%H%M%S)"
compute disks snapshot "$disk" --snapshot-names "$name" --zone "$zone"
[[ $(compute snapshots describe "$name" --format='value(status)') == READY ]] || exit 1
[[ $(compute snapshots describe "$name" --format='value(sourceDiskId)') == "$disk_id" ]] || exit 1
# Retention is deliberately separate. Never expire other backups here.
printf 'Verified snapshot %s. No backups removed.\n' "$name"
