#!/usr/bin/env bash
# Adapts the metrics-server deployment to the single-node kind cluster used in CI:
# * kind kubelets use self-signed serving certificates, hence --kubelet-insecure-tls.
# * the default configuration runs 2 replicas with hard pod anti-affinity which
#   can't be scheduled on a single node.
set -euo pipefail

NAMESPACE="${NAMESPACE:-monitoring}"

kubectl -n "${NAMESPACE}" patch deployment metrics-server --type=json -p='[
  {"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"},
  {"op": "replace", "path": "/spec/replicas", "value": 1}
]'
kubectl -n "${NAMESPACE}" rollout status deployment/metrics-server --timeout=300s
