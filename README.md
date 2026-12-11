# Tacos3Vxxl

Un cluster Kubernetes mono-nœud sur K3s. Il héberge une petite API (FastAPI + Postgres) déployée avec Helm et un pipeline CI/CD.

Le projet couvre :
- le persistent storage ;
- un ingress avec TLS ;
- des network policies ;
- le monitoring, les dashboards et l'alerting ;
- le scan de vulnérabilités.

## Pourquoi K3s

K3s est une distribution Kubernetes légère, certifiée CNCF. Nous l'avons choisie pour quatre raisons :

1. **Peu de ressources.** K3s est un seul binaire. Il utilise environ 500 Mi de RAM pour un nœud. La machine hôte fait déjà tourner d'autres services (homelab Docker), donc la RAM libre est limitée.
2. **Tout est inclus.** K3s contient déjà les composants que les consignes demandent :
   - Traefik comme ingress controller ;
   - local-path-provisioner pour le persistent storage (StorageClass `local-path` par défaut) ;
   - un contrôleur NetworkPolicy (kube-router) : les NetworkPolicies sont appliquées sans CNI en plus.
3. **Kubernetes standard.** K3s passe les tests de conformité CNCF. Les charts Helm et les manifests standards marchent sans changement.
4. **Installation simple.** Une commande installe K3s comme service systemd. Une autre commande le désinstalle.

### Alternatives écartées

| Option | Raison |
|---|---|
| K0s | Aussi léger, mais sans ingress controller ni stockage par défaut : plus de composants à installer. |
| kind / k3d | Le cluster tourne dans des conteneurs Docker. Bien pour des tests, mais moins proche d'un vrai nœud. |
| kubeadm | Kubernetes complet, mais plus lourd et plus long à installer et à maintenir pour un seul nœud. |

## Architecture réseau

L'hôte a déjà un Traefik dans Docker sur les ports 80/443. Ce Traefik reste le point d'entrée. Le Traefik de K3s est exposé en NodePort pour ne pas prendre les ports 80/443.

```
navigateur --HTTPS (cert Let's Encrypt)--> Traefik Docker :443
           --HTTPS (cert cert-manager)----> Traefik K3s NodePort :30443
           --> Ingress --> Service --> Pod
```

- K3s est installé avec `--disable=servicelb`.
- `platform/traefik-config.yaml` (un `HelmChartConfig`) passe le Service Traefik de K3s en `NodePort` 30080 (HTTP) et 30443 (HTTPS).

## Prérequis

- Linux avec systemd (testé sur Ubuntu 26.04).
- Accès `sudo`.
- Ports libres : 6443 (API Kubernetes), 10250 (kubelet), 30080, 30443.
- Si ufw est actif : autoriser `10.42.0.0/16` (pods) et `10.43.0.0/16` (services).

## Installation

### 1. Cluster K3s

```bash
./scripts/install-k3s.sh
```

Le script :
1. copie `platform/traefik-config.yaml` dans `/var/lib/rancher/k3s/server/manifests/` ;
2. installe K3s `v1.37.3+k3s1` sans servicelb ;
3. copie le kubeconfig dans `~/.kube/config` ;
4. installe helm `v4.3.3` ;
5. attend que le nœud soit `Ready`.

Ajoutez cette ligne à votre `~/.zshrc` (ou `~/.bashrc`) :

```bash
export KUBECONFIG=$HOME/.kube/config
```

Vérification :

```bash
kubectl get nodes                          # STATUS = Ready
kubectl get sc                             # local-path (default)
kubectl get svc -n kube-system traefik     # TYPE = NodePort, 80:30080, 443:30443
curl -k https://localhost:30443            # 404 page not found (réponse de Traefik K3s)
```

## Désinstallation

```bash
/usr/local/bin/k3s-uninstall.sh
```
