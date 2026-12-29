# M351 – Mini-project #2: Micro-Cloud on Minikube

A small Flask web service deployed as **3 replicas** on a single-node Minikube
cluster, exposed by a **NodePort Service** that load-balances requests across
the replicas. Every response names the pod that served it, so load balancing
and self-healing can be observed with `curl` and `kubectl`.

## Layout

```
m351-miniproject2/
├── app/
│   ├── app.py              Flask app: /  (text or HTML), /api (JSON), /healthz
│   ├── requirements.txt    flask, gunicorn (pinned)
│   ├── Dockerfile          python:3.12-slim, non-root, gunicorn
│   └── .dockerignore
├── k8s/
│   ├── configmap.yaml      app settings (title, message, version)
│   ├── deployment.yaml     3 replicas, Downward API, probes, limits
│   └── service.yaml        NodePort Service, port 80 -> 5000
├── scripts/
│   ├── common.sh           shared settings and helpers
│   ├── 01-start-cluster.sh Task 1
│   ├── 02-build-image.sh   build the image inside Minikube
│   ├── 03-deploy.sh        Task 2
│   ├── 04-expose.sh        Task 3
│   ├── 05-load-balance.sh  Task 4
│   ├── 06-self-healing.sh  Task 5
│   └── 99-cleanup.sh
├── tests/test_app.py       unit tests of the Flask app
└── Makefile
```

## Prerequisites (macOS)

```bash
brew install minikube kubectl
open -a Docker            # Docker Desktop must be running
```

The image and manifests are OS-independent. The scripts are plain bash and also
run on Linux and on Windows under WSL.

## Run it

With the scripts (each prints the exact command it runs):

```bash
bash scripts/01-start-cluster.sh     # Task 1
bash scripts/02-build-image.sh
bash scripts/03-deploy.sh            # Task 2
bash scripts/04-expose.sh            # Task 3  (keeps the tunnel open until Enter)
bash scripts/05-load-balance.sh      # Task 4  (optional: number of requests)
bash scripts/06-self-healing.sh      # Task 5  (optional: pod name)
bash scripts/99-cleanup.sh           # remove the app (--stop / --delete for the cluster)
```

or `make all`, then `make clean`.

### The same steps by hand (the commands the assignment asks for)

```bash
# Task 1
minikube start --driver=docker
minikube status
kubectl get nodes

# Build the image inside Minikube (no registry)
minikube image build -t m351-web:1.0 app/

# Task 2
kubectl apply -f k8s/
kubectl get pods
kubectl get deployments

# Task 3
kubectl get services
minikube service m351-web-svc --url     # macOS: leave this running, use a 2nd terminal

# Task 4 (in a 2nd terminal, with the URL printed above)
for i in {1..10}; do curl <service-url>; done

# Task 5
kubectl get pods
kubectl delete pod <pod-name>
kubectl get pods
```

## Notes

- **macOS tunnel.** With the docker driver on macOS, `minikube service --url`
  keeps running and the URL works only while it runs. The scripts handle this
  by starting it in the background and closing it at the end.
- **Browser vs curl.** `curl` opens a new connection per request, so successive
  requests reach different pods. A browser reuses its connection (keep-alive),
  so refreshing may show the same pod several times in a row.
- **Image pull policy.** The image only exists inside Minikube, so the
  Deployment uses `imagePullPolicy: IfNotPresent` with a fixed tag (`1.0`).
  With `:latest` Kubernetes would try to pull it from Docker Hub and fail.
- **Namespace.** Everything runs in `default`, so the plain commands from the
  assignment (`kubectl get pods`, `minikube service <name> --url`) work without
  `-n` flags.
