---
layout: article
title: "Kubeflow, KServe, Katib and llm-d on arm64: what actually runs"
summary: "I checked every image in the stack for an arm64 build before putting it on a free Ampere VM. Almost everything is multi-arch. One Kubeflow image is not."
stack: [Kubeflow Pipelines 2.18.3, Katib v0.19.0, KServe v0.21.0, llm-d]
---

Free Arm VMs (Oracle's Always Free Ampere A1 gives 4 OCPUs and 24 GB) are a good home for an MLOps demo cluster. The question is whether the platform images run there. Rather than find out from `exec format error` in a crash-looping pod, I read the image manifests first.

## How to check an image

A multi-arch image has an index manifest that lists one entry per platform. For ghcr.io:

```bash
repo=kubeflow/kfp-api-server; tag=2.18.3
tok=$(curl -s "https://ghcr.io/token?scope=repository:$repo:pull" | jq -r .token)
curl -s -H "Authorization: Bearer $tok" \
  -H "Accept: application/vnd.oci.image.index.v1+json" \
  https://ghcr.io/v2/$repo/manifests/$tag | jq -r '.manifests[].platform.architecture'
```

If the response has no `manifests` list, it is a single-platform image. Fetch its config blob to see which one.

## Results

| Component | Images checked | arm64 |
|---|---|---|
| Kubeflow Pipelines 2.18.3 | api-server, frontend, persistence-agent, scheduled-workflow-controller, cache-server, metadata-envoy, driver, launcher and others | yes |
| Kubeflow Pipelines 2.18.3 | `kfp-metadata-writer` | **amd64 only** |
| Kubeflow Pipelines 2.18.3 | `gcr.io/tfx-oss-public/ml_metadata_store_server` (1.14.0, and every tag through 1.17.1) | **amd64 only** |
| Argo Workflows (used by KFP) | workflow-controller v4.1.7 | yes |
| Katib v0.19.0 | controller, ui, db-manager, file-metrics-collector, suggestion-hyperopt | yes |
| KServe v0.21.0 | controller, sklearnserver, storage-initializer | yes |
| llm-d | router endpoint picker v1.1.0, inference simulator v1.2.0 | yes |
| vLLM | `vllm/vllm-openai-cpu` | yes |
| MLflow | `ghcr.io/mlflow/mlflow` v3.6.0 | yes |

## Working around the two amd64-only images

`metadata-writer` is optional, so I scale it to zero.

The metadata gRPC server is not optional: pipeline runs record their lineage there. On a single node the simplest fix is QEMU user-mode emulation, registered once with a privileged DaemonSet:

```yaml
initContainers:
  - name: install
    image: tonistiigi/binfmt:qemu-v10.2.3
    args: ["--install", "amd64"]
    securityContext: { privileged: true }
```

After that the kubelet can start the amd64 image on an arm64 node. It is slower, but the metadata server is light, so it is a fair trade for a demo. Swap it out once an arm64 build is published.

## Watch the defaults, too

Architecture was not the only surprise. Some charts assume GPU-sized nodes. The llm-d router chart's defaults ask for several CPUs and gigabytes of memory for its proxy and endpoint picker, which would not schedule on a small node. Read `values.yaml` and set requests to what the workload needs before installing.
