# Google Compute Engine snapshot helper

**Migration warning** — This version removes the project-wide deletion of snapshots older than seven days. It never expires backups. Existing local copies keep their previous behavior until replaced. Review existing schedules before migration.

## Before activation

1. Establish a separate retention policy limited to this backup set. Verify expiry scope, recovery requirements and storage costs. Without separate retention, snapshots accumulate indefinitely.
2. Test on an isolated VM and disposable disk first. Use a least-privilege service account that can inspect its own VM and zonal disk, create snapshots, check the resulting snapshot and wait for the operation. The helper needs no snapshot deletion permission. Confirm a restore in isolation.
3. Verify that the first attachment is the disk you intend to back up. The script resolves its attachment alias to a zonal disk in the same project and zone. Regional and cross-project disks are unsupported.
4. Use Bash, curl, GNU date and an authenticated Google Cloud CLI with access to the VM metadata service. Use a trusted system PATH and a dedicated OS account. Do not run this script with sh.

After these checks, invoke the reviewed local copy with Bash. A successful run requires a READY snapshot and a matching source disk ID. A verification failure may leave a snapshot behind. Investigate before retrying. Monitor exit status and backup freshness. This repository does not install a schedule.
