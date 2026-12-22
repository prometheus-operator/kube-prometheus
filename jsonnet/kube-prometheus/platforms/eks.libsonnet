(import '../addons/aws-vpc-cni.libsonnet') +
(import '../addons/managed-cluster.libsonnet') + {
  kubernetesControlPlane+: {
    serviceMonitorCoreDNS+: {
      spec+: {
        endpoints: [
          {
            interval: '15s',
            targetPort: 9153,
          },
        ],
      },
    },
  },
}
