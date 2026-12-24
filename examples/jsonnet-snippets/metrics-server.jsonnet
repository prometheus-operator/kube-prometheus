(import 'kube-prometheus/main.libsonnet') +
{
  values+:: {
    metricsServer+: {
      // Required for clusters without kubelet serving certificates (e.g. kind, minikube).
      kubeletInsecureTLS:: true,
    },
  },
}
