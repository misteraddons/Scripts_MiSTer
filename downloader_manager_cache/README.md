Downloader Manager seed cache
=============================

These TSV files are a fast-start cache for `downloader_manager.sh`.

- `cores.tsv` lists core entries parsed from common Downloader databases.
- `databases.tsv` records the database URLs used for the seed.
- `mras.tsv` maps installed Arcade MRA files to their `<rbf>` target.

The manager can download these files from GitHub so users do not need to build
the cache on first run. Rebuilding locally remains available and is more exact
for a user's current files.
