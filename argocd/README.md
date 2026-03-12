## Install Argo CD

Run the following from the repository root:

```bash
kubectl create namespace argocd
kubectl apply --server-side -k argocd/argocd
```

Wait until the Argo CD pods are running:

```bash
kubectl get pods -n argocd
```
