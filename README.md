# Tacos3Vxxl

Cluster K3s mono-nœud qui héberge le site [Tacos3V](https://github.com/Axelb31/Tacos3V), déployé avec Helm.

## Pourquoi K3s

- Léger : un binaire, peu de RAM.
- Tout inclus : Traefik (ingress), local-path (stockage), NetworkPolicy.
- Kubernetes certifié CNCF : les charts Helm standards marchent.

## Prérequis

- Linux avec systemd et `sudo`.
- Ports libres : 6443, 10250, 30080, 30443.

## Installation

```bash
git clone git@github.com:jnbvnt/Tacos3Vxxl.git && cd Tacos3Vxxl
./scripts/install-k3s.sh
export KUBECONFIG=$HOME/.kube/config
helm install tacos3v charts/tacos3v -n tacos --create-namespace
```

## Vérification

```bash
kubectl get pods -n tacos
curl -k https://localhost:30443/api/health -H 'Host: tacos.k8s.jnbvnt.fr'
```

## Accès

```bash
kubectl port-forward -n tacos svc/frontend 18080:80
```

Ouvrir http://localhost:18080

## Réseau

```
navigateur -> Traefik Docker :443 -> Traefik K3s :30443 -> frontend -> backend
```

Traefik K3s est en NodePort (`platform/traefik-config.yaml`), car le Traefik Docker utilise déjà 80/443.

## Désinstallation

```bash
helm uninstall tacos3v -n tacos
/usr/local/bin/k3s-uninstall.sh
```
