## Getting Started

Clone this repository locally, then follow the steps below to recreate the environment and verify the solution.

## Prerequisites

You will need the following:

- docker runtime and tools
- k3d CLI
- opentofu binary or terraform
- kubectl binary
- git

## Starting point

Use OpenTofu or Terraform to initialise a k3d cluster and PostgreSQL locally from the `tofu` directory.
Install Argo CD into the k3d cluster by following the instructions in the `argocd` directory.

## What this solution does

This repository does the following:

1. Creates a local k3d cluster
2. Starts a PostgreSQL container in Docker
3. Creates a `postgrest` database
4. Creates a PostgreSQL superuser for PostgREST
5. Creates a `postgrest` namespace in Kubernetes
6. Injects a Kubernetes secret from OpenTofu/Terraform
7. Installs PostgREST into the cluster through Argo CD
8. Seeds the database from the cluster using a Kubernetes Job
9. Exposes the API at `http://localhost:8080/todos?select=*`

## Bootstrap infrastructure

From the `tofu` directory run OpenTofu.

### OpenTofu

```bash
cd tofu
tofu init
tofu apply
```

When prompted, confirm the apply.
This creates the k3d cluster, starts PostgreSQL, creates the required database roles, creates the `postgrest` namespace, and creates the Kubernetes secret required by PostgREST.

## Install Argo CD

From the repository root run the commands in `argocd/README.md`.

## Deploy PostgREST

After Argo CD is installed, apply the application manifest:
```bash
kubectl apply -f argocd/apps/postgrest.yaml
```

Then watch the resources:
```bash
kubectl get pods -n argocd
kubectl get pods -n postgrest
kubectl get jobs -n postgrest
kubectl get ingress -n postgrest
```

## Verify the result

Open the following URL in your browser:
```text
http://localhost:8080/todos?select=*
```

Or from the command line:
```bash
curl http://localhost:8080/todos?select=*
```

## Notes

- PostgreSQL is exposed on `localhost:5432`
- The k3d cluster publishes `localhost:8080` to the cluster ingress
- PostgREST connects to PostgreSQL using `host.k3d.internal`
