# 00-bootstrap uses local state initially to create the S3 state bucket.
# After applying, you may optionally migrate its state into the created bucket
# using `use_lockfile = true` (Terraform >= 1.10 native S3 state locking).
