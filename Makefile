# Default target
.DEFAULT_GOAL := help

# OpenTofu binary override, e.g. make plan TOFU=/path/to/tofu
TOFU ?= tofu

# Optional variables passed to the root configuration.
# E.g. make plan ENABLE_INGRESS_LB=true WORKER_NODE_COUNT=2
TOFU_ARGS =
ifdef ENABLE_INGRESS_LB
  TOFU_ARGS += -var="enable_ingress_lb=$(ENABLE_INGRESS_LB)"
endif
ifdef WORKER_NODE_COUNT
  TOFU_ARGS += -var="worker_node_count=$(WORKER_NODE_COUNT)"
endif
ifdef CONTROL_PLANE_NODE_COUNT
  TOFU_ARGS += -var="control_plane_node_count=$(CONTROL_PLANE_NODE_COUNT)"
endif
ifdef DOCKER_HOST
  TOFU_ARGS += -var="docker_host=$(DOCKER_HOST)"
endif
ifdef KIND_CLUSTER_NODE_IMAGE
  TOFU_ARGS += -var="kind_cluster_node_image=$(KIND_CLUSTER_NODE_IMAGE)"
endif

# Auto-approval is opt-in only.
ifeq ($(AUTO_APPROVE),1)
  APPROVAL_FLAGS := -auto-approve
else
  APPROVAL_FLAGS :=
endif

# Shared recipe command interface, e.g. make recipe-plan RECIPE=basic
RECIPE_DIR = recipes/$(RECIPE)
RECIPE_CHECK = @if [ -z "$(RECIPE)" ]; then echo "ERROR: RECIPE is required. Example: make recipe-plan RECIPE=basic" >&2; exit 2; fi; if [ ! -f "$(RECIPE_DIR)/main.tofu" ]; then echo "ERROR: Unknown recipe '$(RECIPE)'. Choose a directory under recipes/." >&2; exit 2; fi

# Resolve the target from state, never from the user's active kubectl context.
define kube_target
KUBECONFIG_PATH=$$($(TOFU) output -raw kubeconfig_path); \
CLUSTER_CONTEXT=$$($(TOFU) output -raw cluster_context); \
if [ -z "$$CLUSTER_CONTEXT" ] || [ ! -f "$$KUBECONFIG_PATH" ]; then \
	echo "Missing cluster context or kubeconfig. Apply the configuration first." >&2; exit 1; \
fi; \
kube() { kubectl --kubeconfig="$$KUBECONFIG_PATH" --context="$$CLUSTER_CONTEXT" --request-timeout=15s "$$@"; }; \
kube config get-contexts "$$CLUSTER_CONTEXT" -o name | grep -Fx -- "$$CLUSTER_CONTEXT" >/dev/null
endef

define recipe_kube_target
KUBECONFIG_PATH=$$($(TOFU) -chdir="$(RECIPE_DIR)" output -raw kubeconfig_path 2>/dev/null || true); \
if [ -z "$$KUBECONFIG_PATH" ]; then \
	echo "Recipe '$(RECIPE)' does not expose a single kubeconfig_path output. Showing outputs:" >&2; \
	$(TOFU) -chdir="$(RECIPE_DIR)" output >&2; exit 1; \
fi; \
CLUSTER_CONTEXT=$$($(TOFU) -chdir="$(RECIPE_DIR)" output -raw cluster_context); \
if [ -z "$$CLUSTER_CONTEXT" ] || [ ! -f "$$KUBECONFIG_PATH" ]; then \
	echo "Missing cluster context or kubeconfig. Apply the recipe first." >&2; exit 1; \
fi; \
kube() { kubectl --kubeconfig="$$KUBECONFIG_PATH" --context="$$CLUSTER_CONTEXT" --request-timeout=15s "$$@"; }; \
kube config get-contexts "$$CLUSTER_CONTEXT" -o name | grep -Fx -- "$$CLUSTER_CONTEXT" >/dev/null
endef

# Variables for building node images
KUBERNETES_VERSION ?= v1.37.0
IMAGE_NAME ?= kindest/node:$(KUBERNETES_VERSION)

.PHONY: help init validate plan plan-destroy apply destroy up down status check lint format build-node-image recipe-init recipe-plan recipe-apply recipe-status recipe-destroy recipe-plan-destroy

help: ## Show this help message
	@echo "Usage: make [target] [RECIPE=<name>] [AUTO_APPROVE=1]"
	@echo ""
	@echo "Targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

init: ## Initialize the OpenTofu working directory
	@echo "Initializing OpenTofu..."
	@$(TOFU) init

validate: ## Validate the root configuration
	@$(TOFU) validate

plan: ## Show the root infrastructure plan
	@$(TOFU) plan $(TOFU_ARGS)

plan-destroy: ## Show the root destruction plan
	@$(TOFU) plan -destroy $(TOFU_ARGS)

apply: ## Apply the root configuration with approval unless AUTO_APPROVE=1
	@echo "Applying OpenTofu configuration..."
	@$(TOFU) apply $(APPROVAL_FLAGS) $(TOFU_ARGS)

destroy: ## Destroy the root configuration with approval unless AUTO_APPROVE=1
	@echo "Destroying OpenTofu configuration..."
	@$(TOFU) destroy $(APPROVAL_FLAGS) $(TOFU_ARGS)

up: apply ## Provision the Kind cluster and optional controller (apply alias)

down: destroy ## Destroy the Kind cluster and resources (destroy alias)

status: ## Show cluster status using the context reported by OpenTofu
	@set -eu; $(kube_target); \
	echo "Context: $$CLUSTER_CONTEXT"; \
	echo "Kubeconfig: $$KUBECONFIG_PATH"; \
	CLUSTER_NAME=$$($(TOFU) output -raw cluster_name); \
	echo "=== Kind/Docker containers ==="; \
	docker ps --filter "label=io.x-k8s.kind.cluster=$$CLUSTER_NAME" --format '{{.Names}}'; \
	docker ps --filter name='^/cloud-provider-kind$$' --format '{{.Names}}: {{.Status}}'; \
	echo "=== Kubernetes nodes ==="; \
	kube get nodes

check: ## Check formatting and validate the root configuration
	@echo "Checking formatting (tofu fmt -check)..."
	@$(TOFU) fmt -check -recursive || { echo "Formatting issues found. Run 'make format' to fix." >&2; exit 1; }
	@echo "Validating configuration (tofu validate)..."
	@$(TOFU) validate

lint: check

format: ## Format all OpenTofu configuration files
	@echo "Formatting OpenTofu files..."
	@$(TOFU) fmt -recursive

build-node-image: ## Build a Kind node-image from Kubernetes release binaries (requires KUBERNETES_VERSION)
	@echo "Building node-image from Kubernetes release binaries for version $(KUBERNETES_VERSION)..."
	kind build node-image --type release --image=$(IMAGE_NAME) $(KUBERNETES_VERSION)

recipe-init: ## Initialize a recipe working directory (RECIPE=<name>)
	$(RECIPE_CHECK)
	@echo "Initializing recipe $(RECIPE)..."
	@$(TOFU) -chdir="$(RECIPE_DIR)" init

recipe-plan: ## Show a recipe plan (RECIPE=<name>)
	$(RECIPE_CHECK)
	@$(TOFU) -chdir="$(RECIPE_DIR)" plan

recipe-plan-destroy: ## Show a recipe destruction plan (RECIPE=<name>)
	$(RECIPE_CHECK)
	@$(TOFU) -chdir="$(RECIPE_DIR)" plan -destroy

recipe-apply: ## Apply a recipe with approval unless AUTO_APPROVE=1 (RECIPE=<name>)
	$(RECIPE_CHECK)
	@echo "Applying recipe $(RECIPE)..."
	@$(TOFU) -chdir="$(RECIPE_DIR)" apply $(APPROVAL_FLAGS)

recipe-destroy: ## Destroy a recipe with approval unless AUTO_APPROVE=1 (RECIPE=<name>)
	$(RECIPE_CHECK)
	@echo "Destroying recipe $(RECIPE)..."
	@$(TOFU) -chdir="$(RECIPE_DIR)" destroy $(APPROVAL_FLAGS)

recipe-status: ## Show a single-cluster recipe's status (RECIPE=<name>)
	$(RECIPE_CHECK)
	@set -eu; $(recipe_kube_target); \
	echo "Context: $$CLUSTER_CONTEXT"; \
	echo "Kubeconfig: $$KUBECONFIG_PATH"; \
	CLUSTER_NAME=$$($(TOFU) -chdir="$(RECIPE_DIR)" output -raw cluster_name); \
	echo "=== Kind/Docker containers ==="; \
	docker ps --filter "label=io.x-k8s.kind.cluster=$$CLUSTER_NAME" --format '{{.Names}}'; \
	docker ps --filter name='^/cloud-provider-kind$$' --format '{{.Names}}: {{.Status}}'; \
	echo "=== Kubernetes nodes ==="; \
	kube get nodes
