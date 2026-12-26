# Tech Fest Website - Infrastructure as Code

Terraform builds the network and the servers on AWS. Ansible installs and configures the website.
Everything is created with a few commands and fully removed with `terraform destroy`.

![Architecture](docs/architecture.png)

## Repository layout

```
terraform/   VPC, subnets, internet gateway, route table, security group, EC2, outputs, S3 backend
ansible/     inventory, site.yml, roles: common, webserver, nginx_lb
scripts/     helper scripts (install tools, create state bucket, build inventory)
docs/        architecture diagram
.github/     GitHub Actions workflow (terraform validate + ansible syntax check)
Makefile     short names for every command used in the demo
```

## Lab requirements -> where they are done

| # | Requirement | Where |
|---|-------------|-------|
| 1 | Repo with terraform/, ansible/, README, .gitignore | this repo |
| 2 | VPC, 2 public subnets in 2 AZs, IGW, route table | `terraform/network.tf` |
| 3 | SSH only from my IP, HTTP from anywhere | `terraform/security.tf` |
| 4 | 2+ Ubuntu EC2, free-tier type, variables, validation | `terraform/compute.tf`, `variables.tf` |
| 5 | Remote state in S3, public IPs as outputs | `terraform/backend.tf`, `outputs.tf` |
| 6 | Inventory from Terraform output, ping | `scripts/make-inventory.sh`, `make ping` |
| 7 | Playbook: update, install web server, copy page, start service, hostname on page | `ansible/site.yml`, roles `common`, `webserver` |
| 8 | Load balancer, one address, refresh shows different servers | role `nginx_lb`, `make check-lb` |
| 9 | Second playbook run changed=0, `terraform plan` no changes | `make deploy` twice, `make plan` |
| 10 | Destroy everything | `make destroy` |

## Quick start

Run everything inside a Codespace (or any Linux shell) from the repo root.

```bash
make tools                                   # aws cli, terraform, ansible, jq (once)
aws configure                                # access key, secret, region
ssh-keygen -t ed25519 -f ~/.ssh/techfest_key -N ""   # once; private key never leaves this machine
make bootstrap                               # creates the S3 state bucket (once)
make init
make plan
make apply
```

Wait 1-2 minutes for the servers to boot, then:

```bash
make inventory       # writes ansible/inventory.ini from terraform output
make ping            # every host must answer SUCCESS
make deploy          # first run: changes everything
make check-lb        # prints web-1 / web-2 alternating
make deploy          # second run: changed=0
make plan            # "No changes."
```

Open `terraform -chdir=terraform output website_url` in a browser (type `http://`, not `https://`).

Remove everything:

```bash
make destroy
```

The S3 state bucket is kept on purpose (it holds no cost to speak of). To remove it after the final evaluation: `scripts/delete-state-bucket.sh`.

## Design decisions (open-ended part)

### Network
- VPC `10.0.0.0/16`, two public subnets `10.0.1.0/24` and `10.0.2.0/24`, each in a **different Availability Zone**, so one AZ failing does not take the whole site down.
- Public subnets only, **no NAT gateway** (a NAT gateway costs money per hour; the servers only need outbound internet to install packages, which the internet gateway already gives them).
- One route table: `0.0.0.0/0` -> internet gateway.

### Web server and how files are delivered
- **Nginx** on the web servers and on the load balancer: light, fast, same tool as Lab 12.
- **Ansible delivers the files**: the page is a Jinja2 template (shows the server label, hostname and private IP), the stylesheet is copied. No manual SSH editing, so the result is repeatable and idempotent.
- Load balancer: **Nginx on its own small EC2** (round robin, `max_fails`/`fail_timeout` skip a dead server) instead of an AWS ALB: cheaper, simple to explain, and new accounts are sometimes not allowed to create ALBs.

### Secrets and safety
- Only the **public key** is given to Terraform. The private key `~/.ssh/techfest_key` stays on my machine and is git-ignored.
- `.gitignore` blocks state files, `.terraform/`, `*.tfvars`, `backend.hcl`, keys (`*.pem`, `techfest_key*`) and the generated inventory.
- State lives in a **private, versioned, encrypted (AES256)** S3 bucket with public access blocked, with S3 lockfile locking (`use_lockfile`).
- The bucket is created by a script **outside** Terraform, so `terraform destroy` can never delete its own state.
- SSH (22) is open only to my current IP, found automatically with checkip.amazonaws.com (or set `admin_cidr`).
- IMDSv2 required on instances, root volumes encrypted.
- No AWS keys in the repo; they come from `aws configure`.

### Cost control
- `t3.micro` / `t2.micro` only (a validation rule rejects bigger types), 8 GB gp3 root disks, 2 web servers + 1 load balancer.
- Number of servers limited to 2-4 by a validation rule.
- Every resource is tagged (`Project`, `Environment`, `Owner`, `ManagedBy`) through `default_tags`, so leftovers are easy to find in the console.
- Everything is destroyed after use.

### Extra feature: Ansible roles
The playbook is split into three roles (`common`, `webserver`, `nginx_lb`). Each role does one job and can be reused or tested alone. A small **GitHub Actions** workflow also runs `terraform fmt -check`, `terraform validate` and an Ansible syntax check on every push.

## Variables

| Variable | Default | Rule |
|----------|---------|------|
| `region` | `ap-south-1` | must look like a region name |
| `instance_type` | `t3.micro` | only `t2.micro` or `t3.micro` |
| `server_count` | `2` | 2 to 4 |
| `vpc_cidr` | `10.0.0.0/16` | valid CIDR |
| `public_subnet_cidrs` | two /24s | at least 2, valid CIDRs |
| `admin_cidr` | auto-detected | empty = my current IP /32 |

Change them in `terraform/terraform.tfvars` (copy from `terraform.tfvars.example`) or with `-var`.

## Known trade-offs
- The lab asks for HTTP from anywhere, so the web servers are reachable directly as well as through the load balancer. In production I would restrict their port 80 to the load balancer's security group.
- One load balancer instance is a single point of failure (an ALB would be managed and multi-AZ).
- HTTP only, no TLS/domain.
- Servers sit in public subnets with public IPs to avoid NAT cost; a private-subnet design with a bastion/NAT would be safer.
