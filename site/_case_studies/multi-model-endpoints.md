---
layout: article
order: 2
title: "Cutting inference cost 60% with multi-model endpoints"
context: Southwest Airlines flight management platform
summary: "Consolidated 8 models from one SageMaker endpoint each onto 3 multi-model endpoints, behind AppSync, with automated deployment."
metric: "8 endpoints → 3 · ~60% lower hosting cost"
stack: [SageMaker, AppSync, Terraform, CloudWatch]
---

## The problem

Each of the platform's 8 ML models had its own SageMaker endpoint. Every endpoint is at least one always-on instance, in each region, so hosting cost grew with the number of models rather than with traffic.

## What I did

**Grouped models onto SageMaker Multi-Model Endpoints.** A multi-model endpoint loads models from S3 on demand and shares one fleet across them. The 8 models now run on 3 endpoints.

**Kept one API for callers.** The endpoints sit behind AWS AppSync, so applications call the same API regardless of which endpoint hosts a model.

**Automated the deploys.** Deployment pipelines publish model artifacts and update the endpoints, with the same Terraform and CI/CD gates as the rest of the platform: `terraform test` with mocked providers, tflint, pre-commit, plan and deploy stages, and pytest audits after each deploy.

**Watched the right errors.** I added log-based SageMaker error metrics to a shared Terraform observability module, and removed alarms that fired without a real problem.

## Result

| | Before | After |
|---|---|---|
| Endpoints | 8 | 3 |
| Hosting cost | baseline | about 60% lower |
| Caller interface | per-model endpoints | one AppSync API |

## Trade-offs

Multi-model endpoints load a model on first use, so a rarely called model can see a cold start. That is why the models are grouped onto 3 endpoints by their traffic and resource needs rather than onto one.
