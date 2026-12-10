---
layout: article
order: 3
title: "Shipping an LLM agent as a versioned model"
context: LiveHaul logistics assistant
summary: "Treated a natural-language agent for logistics data as a model: packaged, versioned per user role, and deployed through the same pipeline as the rest of the platform."
metric: "one registered model per role · trace per request"
stack: [MLflow, Unity Catalog, Kubernetes, FastAPI, Prometheus, Grafana]
---

## The idea

The assistant answers questions about trucking operations data. Instead of deploying it as an app that happens to call an LLM, I packaged the agent itself as a model, so it gets the same versioning, review and rollback as any other model.

## Delivery flow

Terraform → Docker build and Trivy scan → kube-linter and dry run → Kubernetes deploy → MLflow model registration → smoke tests

## How each part works

**Packaging.** The agent is logged as an MLflow pyfunc with its source code and a fixed signature, and registered in Unity Catalog. There is one registered model per user role.

**Serving.** An OpenAI-compatible FastAPI service streams responses. It reads the role from the identity token, caches loaded models, and makes tracking calls without blocking the response.

**Observability.** Every request produces an MLflow trace, with spans for the agent loop and each tool call. Automated production scorers and human feedback are attached to traces, and Evidently AI watches for data and model drift. Prometheus, Grafana and Loki cover the platform.

**Platform.** Kubernetes with startup, liveness and readiness probes, autoscaling, spot nodes for cost, secrets from a key vault, and one-click rollback.
