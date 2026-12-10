---
layout: article
order: 1
title: "Regional failover: from 60 minutes to 53 seconds"
context: Southwest Airlines flight management platform
summary: "Replaced a manual, hour-long region switch with an automated router that detects a failed region and moves traffic in under a minute."
metric: "~60 min manual → 53 s automated · 3-minute RTO"
stack: [CloudFront, Lambda@Edge, CloudWatch, Lambda, Terraform]
---

## The problem

The flight management platform serves more than 100 airport stations. It ran in two AWS regions, us-east-1 and us-west-2, but moving traffic from one to the other was a manual runbook that took about an hour. For an airline operations tool, an hour of degraded service at a station is expensive.

## What I built

**Identical stacks in both regions.** A single Terraform setting, the deployment strategy, drives a `for_each` that provisions the same stack in each region for dev, qa and prod. The standby region is never a hand-built copy that drifts.

**A latency-based router at the edge.** CloudFront with Lambda@Edge picks the region for each request. Under normal conditions that is the lowest-latency healthy region.

**Health that reflects the real application.** Python Lambdas run health checks against the internal ALBs and proxy traffic to them. Canary probes run every 10 seconds, so a failure is caught by the probe, not by a user.

**Alarms that act.** CloudWatch alarms on the probes trigger the switch. The same alarms feed the enterprise incident pipeline (SNS, SQS, Step Functions, ServiceNow) with severity-based routing and automatic clear events, so on-call sees the failover and the recovery.

## Result

| | Before | After |
|---|---|---|
| Time to move traffic | ~60 minutes, manual | 53 seconds, automated |
| Recovery time objective | none formal | 3 minutes |
| Standby region | rebuilt when needed | identical, always deployed |

I documented the design, its running cost and the gaps that remain, so the team can decide what to close next.

## What made it work

- Failover is only as good as the health signal, so the probes check the application behind the ALBs, not only the load balancer.
- Keeping both regions on one Terraform definition meant the standby was tested by every normal deploy.
