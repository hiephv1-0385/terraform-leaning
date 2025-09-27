SHELL:=/bin/bash
###################
# For Terraform
###################
#Set ENV & SERVICE
.PHONY: set_env
set_env:
ifndef e
$(error Error: ENV is undefined, please add to your command `e=dev or e=stg or e=prod or e=...`)
endif

.PHONY: check_env
check_env: set_env
ifeq ($(filter %$(e)/,$(shell ls -d terraform/envs/*/)),)
$(error Error: ENV defined is "$(e)" but not exists)
else
$(info ENV: "$(e)")
endif

.PHONY: set_service
set_service:
ifndef s
s := SERVICE
endif

.PHONY: check_service
check_service: check_env set_service
	@if [ "$$s" = "SERVICE" ]; then \
		echo 'Error: SERVICE is required but no definition was found, still default value: "$(s)"' && \
		exit 1; \
	else \
		echo 'SERVICE: "$(s)"'; \
	fi
	@if [ ! -d "terraform/envs/$(e)/$(s)" ]; then \
		echo 'Error: SERVICE defined is "$(s)" but not exists in "$(e)"' && \
		exit 1; \
	fi

###################
# General Terraform
###################

.PHONY: fmt
fmt:
	terraform fmt -recursive

.PHONY: symlink
symlink: check_service
	cd terraform/envs/$(e)/$(s) && \
	ln -sfn ../_variables.tf _variables.tf

.PHONY: symlink_all
symlink_all: check_env
	for service in $$(ls terraform/envs/$(e) | grep -E '^[0-9]'); do \
		cd terraform/envs/$(e)/$$service && \
		ln -sfn ../_variables.tf _variables.tf && \
		cd ../../../../; \
	done

.PHONY: unsymlink
unsymlink: check_service
	cd terraform/envs/$(e)/$(s) && \
	rm -f _variables.tf

.PHONY: unsymlink_all
unsymlink_all: check_env
	for service in $$(ls terraform/envs/$(e) | grep -E '^[0-9]'); do \
		cd terraform/envs/$(e)/$$service && \
		rm -f _variables.tf && \
		cd ../../../../; \
	done

.PHONY: init
init: check_service
	cd terraform/envs/$(e)/$(s) && terraform init

.PHONY: init_upgrade
init_upgrade: check_service
	cd terraform/envs/$(e)/$(s) && terraform init -upgrade

.PHONY: init_migrate
init_migrate: check_service
	cd terraform/envs/$(e)/$(s) && terraform init -migrate-state

.PHONY: init_all
init_all: check_env
	for service in $$(ls terraform/envs/$(e) | grep -E '^[0-9]'); do \
		echo "Initializing $$service..."; \
		cd terraform/envs/$(e)/$$service && terraform init && cd ../../../../; \
	done

.PHONY: plan
plan: check_service
	cd terraform/envs/$(e)/$(s) && terraform plan -var-file="../terraform.$(e).tfvars"

.PHONY: plan_all
plan_all: check_env
	for service in $$(ls terraform/envs/$(e) | grep -E '^[0-9]'); do \
		echo "Planning $$service..."; \
		cd terraform/envs/$(e)/$$service && terraform plan -var-file="../terraform.$(e).tfvars" && cd ../../../../; \
	done

.PHONY: apply
apply: check_service
	cd terraform/envs/$(e)/$(s) && terraform apply -var-file="../terraform.$(e).tfvars"

.PHONY: apply_all
apply_all: check_env
	for service in $$(ls terraform/envs/$(e) | grep -E '^[0-9]'); do \
		echo "Applying $$service..."; \
		cd terraform/envs/$(e)/$$service && terraform apply -var-file="../terraform.$(e).tfvars" && cd ../../../../; \
	done

.PHONY: destroy
destroy: check_service
	cd terraform/envs/$(e)/$(s) && terraform destroy -var-file="../terraform.$(e).tfvars"

.PHONY: destroy_all
destroy_all: check_env
	for service in $$(ls terraform/envs/$(e) | grep -E '^[0-9]' | sort -r); do \
		echo "Destroying $$service..."; \
		cd terraform/envs/$(e)/$$service && terraform destroy -var-file="../terraform.$(e).tfvars" && cd ../../../../; \
	done

.PHONY: output
output: check_service
	cd terraform/envs/$(e)/$(s) && terraform output

.PHONY: output_all
output_all: check_env
	for service in $$(ls terraform/envs/$(e) | grep -E '^[0-9]'); do \
		echo "Outputs for $$service:"; \
		cd terraform/envs/$(e)/$$service && terraform output && cd ../../../../; \
	done