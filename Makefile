# Short names for the commands used in the demo. Every target is just a normal command;
# the same commands are written out in README.md.
SHELL := /bin/bash
TF    := terraform -chdir=terraform
# ANSIBLE_CONFIG is set on purpose: Ansible ignores an ansible.cfg that sits in a
# world-writable folder (such as /workspaces in a Codespace), but it always accepts this variable.
ANS   := cd ansible && ANSIBLE_CONFIG=./ansible.cfg

.PHONY: tools bootstrap init fmt validate plan apply inventory ping deploy check-lb destroy

tools:      ## install aws cli, terraform, ansible, jq
	./scripts/install-tools.sh

bootstrap:  ## create the S3 bucket for the remote state
	./scripts/bootstrap-state.sh

init:       ## download providers and connect to the S3 backend
	$(TF) init -backend-config=backend.hcl

fmt:
	$(TF) fmt -recursive

validate:
	$(TF) validate

plan:
	$(TF) plan

apply:      ## create the network, the servers and the load balancer
	$(TF) apply -auto-approve

inventory:  ## build ansible/inventory.ini from the Terraform outputs
	./scripts/make-inventory.sh

ping:       ## test the SSH connection to every server
	$(ANS) ansible all -m ping

deploy:     ## install and configure the website (run twice: second run = changed=0)
	$(ANS) ansible-playbook site.yml

check-lb:   ## ask the load balancer six times; the servers must alternate
	@LB=$$($(TF) output -raw lb_public_ip); \
	for i in 1 2 3 4 5 6; do curl -s http://$$LB/ | grep -o 'class="label">[^<]*' | sed 's/class="label">//'; done

destroy:    ## remove everything Terraform created
	$(TF) destroy -auto-approve
