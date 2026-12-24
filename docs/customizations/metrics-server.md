### Resource metrics API

kube-prometheus deploys [metrics-server](https://github.com/kubernetes-sigs/metrics-server) to serve the Kubernetes resource metrics API (`metrics.k8s.io`). This API provides the CPU and memory usage of nodes and pods consumed by `kubectl top`, the Horizontal Pod Autoscaler and the Vertical Pod Autoscaler.

The implementation is selected by the `values.common.resourceMetricsAPI` field:

| Value                        | Description                                                                        |
|------------------------------|------------------------------------------------------------------------------------|
| `'metrics-server'` (default) | Deploy metrics-server and register the `v1beta1.metrics.k8s.io` APIService.        |
| `'none'`                     | Deploy nothing. Use it when the cluster already provides the resource metrics API. |

> [!IMPORTANT]
> Previous releases of kube-prometheus deployed [prometheus-adapter](https://github.com/kubernetes-sigs/prometheus-adapter) by default. prometheus-adapter is [being deprecated](https://github.com/kubernetes-sigs/prometheus-adapter/issues/701) by SIG Instrumentation and has been removed from kube-prometheus, including the `custom-metrics` and `external-metrics` addons. See [Migrating from prometheus-adapter](#migrating-from-prometheus-adapter).

#### Configuring metrics-server

```jsonnet mdox-exec="cat examples/jsonnet-snippets/metrics-server.jsonnet"
(import 'kube-prometheus/main.libsonnet') +
{
  values+:: {
    metricsServer+: {
      // Required for clusters without kubelet serving certificates (e.g. kind, minikube).
      kubeletInsecureTLS:: true,
    },
  },
}
```

##### When to set kubeletInsecureTLS

On clusters that do not use proper kubelet serving certificates (for example, kind, minikube, or clusters without a kubelet-serving CA), set `kubeletInsecureTLS:: true`. On production clusters with a properly configured kubelet PKI, this should be left at the default (`false`).

##### Single-node clusters

The default configuration deploys 2 replicas with hard pod anti-affinity, which requires at least 2 nodes. On single-node clusters (minikube, single-node kind, etc.), set `replicas:: 1` or switch to soft anti-affinity (see also the `anti-affinity` addon):

```jsonnet
values+:: {
  metricsServer+: {
    replicas:: 1,
  },
},
```

##### Available configuration

The following hidden fields can be overridden in `values.metricsServer`:

| Field                        | Default                                      | Description                                   |
|------------------------------|----------------------------------------------|-----------------------------------------------|
| `replicas`                   | `2`                                          | Number of metrics-server replicas             |
| `resources`                  | `{requests: {cpu: '100m', memory: '200Mi'}}` | Resource requests/limits                      |
| `kubeletInsecureTLS`         | `false`                                      | Skip kubelet TLS verification                 |
| `metricResolution`           | `'15s'`                                      | How often metrics are scraped from kubelets   |
| `securePort`                 | `10250`                                      | Metrics-server HTTPS port                     |
| `extraArgs`                  | `[]`                                         | Additional command-line arguments             |
| `podAntiAffinity`            | `'hard'`                                     | Pod anti-affinity type (`'hard'` or `'soft'`) |
| `podAntiAffinityTopologyKey` | `'kubernetes.io/hostname'`                   | Topology key for anti-affinity                |
| `insecureSkipTLSVerify`      | `true`                                       | APIService TLS verification                   |
| `priorityClassName`          | `'system-cluster-critical'`                  | Pod priority class                            |

#### Disabling metrics-server

Only one provider of the `v1beta1.metrics.k8s.io` APIService can exist in a cluster. When the cluster already provides the resource metrics API (for example a managed Kubernetes service or a separately installed metrics-server), disable the kube-prometheus one:

```jsonnet mdox-exec="cat examples/jsonnet-snippets/resource-metrics-api-none.jsonnet"
(import 'kube-prometheus/main.libsonnet') +
{
  values+:: {
    common+: {
      resourceMetricsAPI:: 'none',
    },
  },
}
```

#### Emitting manifests

If you are writing your own top-level jsonnet (instead of using `example.jsonnet`), emit the resource metrics manifests using the helper library:

```jsonnet
(import 'kube-prometheus/lib/resource-metrics-api.libsonnet')(kp)
```

It returns the metrics-server manifests or an empty object, depending on the `resourceMetricsAPI` field.

#### Migrating from prometheus-adapter

Setting `values.common.resourceMetricsAPI:: 'prometheus-adapter'` now fails with an error, and the `prometheusAdapter` component, the `values.prometheusAdapter` field as well as the `custom-metrics.libsonnet` and `external-metrics.libsonnet` addons no longer exist. Remove any reference to them from your jsonnet code.

##### Custom and external metrics

metrics-server only implements the resource metrics API. kube-prometheus doesn't provide an implementation of the custom metrics (`custom.metrics.k8s.io`) and external metrics (`external.metrics.k8s.io`) APIs anymore. The suggested replacement is [KEDA](https://keda.sh/) which can scale workloads based on Prometheus queries with its [Prometheus scaler](https://keda.sh/docs/latest/scalers/prometheus/). KEDA isn't deployed by kube-prometheus, refer to the [KEDA documentation](https://keda.sh/docs/latest/deploy/) for installation instructions.

##### Removing prometheus-adapter resources

`kubectl apply` doesn't delete the prometheus-adapter resources from an existing installation. The `v1beta1.metrics.k8s.io` APIService and the `system:aggregated-metrics-reader` ClusterRole are shared by both implementations and are updated in place when the new manifests are applied. The remaining prometheus-adapter resources can be deleted once metrics-server is running (replace `monitoring` with your namespace if needed):

```shell
kubectl -n monitoring delete deployment,service,serviceaccount,configmap,networkpolicy,poddisruptionbudget,servicemonitor -l app.kubernetes.io/name=prometheus-adapter
kubectl delete clusterrole prometheus-adapter resource-metrics-server-resources
kubectl delete clusterrolebinding prometheus-adapter resource-metrics:system:auth-delegator
kubectl -n kube-system delete rolebinding resource-metrics-auth-reader
```

If the `custom-metrics` or `external-metrics` addons were used, also delete their resources:

```shell
kubectl delete apiservice v1beta1.custom.metrics.k8s.io v1beta2.custom.metrics.k8s.io v1beta1.external.metrics.k8s.io --ignore-not-found
kubectl delete clusterrole custom-metrics-server-resources external-metrics-server-resources --ignore-not-found
kubectl delete clusterrolebinding custom-metrics-server-resources hpa-controller-custom-metrics external-metrics-server-resources hpa-controller-external-metrics --ignore-not-found
```

> [!WARNING]
> Delete the `custom.metrics.k8s.io` and `external.metrics.k8s.io` APIServices only after the workloads depending on them have been migrated (e.g. to KEDA). Stale APIServices pointing to a non-existent service make API discovery report errors.
