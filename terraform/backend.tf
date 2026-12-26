# Remote state in S3. The bucket name is NOT written here (a backend block cannot
# use variables). It is passed at init time:  terraform init -backend-config=backend.hcl
# scripts/bootstrap-state.sh creates the bucket and writes backend.hcl for you.
terraform {
  backend "s3" {
    key          = "techfest/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
