// Emits manifests for the configured resource metrics API implementation.
// Returns an empty object when values.common.resourceMetricsAPI is 'none'.
function(kp)
  if kp.values.common.resourceMetricsAPI == 'metrics-server' then {
    ['metrics-server-' + name]: kp.metricsServer[name]
    for name in std.objectFields(kp.metricsServer)
  } else if kp.values.common.resourceMetricsAPI == 'none' then
    {}
  else if kp.values.common.resourceMetricsAPI == 'prometheus-adapter' then
    error 'prometheus-adapter has been removed from kube-prometheus, use "metrics-server" (default) or "none" for values.common.resourceMetricsAPI. KEDA is the suggested replacement for the custom and external metrics APIs.'
  else
    error 'unsupported values.common.resourceMetricsAPI %s, must be "metrics-server" or "none"' % std.toString(kp.values.common.resourceMetricsAPI)
