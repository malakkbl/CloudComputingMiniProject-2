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
│   ├── common.sh           shared settings, helpers, macOS/WSL detection
│   ├── 00-check-env.sh     check the machine before Task 1
│   ├── 01-start-cluster.sh Task 1
│   ├── 02-build-image.sh   build the image inside Minikube
│   ├── 03-deploy.sh        Task 2
│   ├── 04-expose.sh        Task 3
│   ├── 05-load-balance.sh  Task 4
│   ├── 06-self-healing.sh  Task 5
│   └── 99-cleanup.sh
├── tests/test_app.py       unit tests of the Flask app
├── .gitattributes          force Unix line endings (Windows teammate)
├── .editorconfig           same file format in every editor
└── Makefile
```

## One setup for the whole team

The app image (`app/Dockerfile`) is Linux and identical on every machine.
Minikube runs on each laptop's Docker Desktop, and **the same bash scripts**
drive everything:

| Teammate | Where to run the scripts |
|----------|--------------------------|
| macOS    | Terminal                 |
| Windows  | **Ubuntu on WSL2** (not PowerShell, not Git Bash) |

### macOS setup

```bash
brew install minikube kubectl
open -a Docker                      # Docker Desktop must be running
```

### Windows setup (WSL2)

1. **Install WSL2 with Ubuntu.** In PowerShell *as Administrator*, run the
   command below, then reboot and open the **Ubuntu** app once to create a user.
   ```powershell
   wsl --install -d Ubuntu
   ```
2. **Docker Desktop.** Install it, then go to *Settings → General* and check
   *Use the WSL 2 based engine*. In *Settings → Resources → WSL integration*,
   enable **Ubuntu**, then click *Apply & restart*.
3. **Install the Linux tools inside Ubuntu.** These are the official
   minikube and kubectl install commands for Linux x86-64:
   ```bash
   sudo apt update && sudo apt install -y curl make unzip dos2unix
   curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
   sudo install minikube-linux-amd64 /usr/local/bin/minikube && rm minikube-linux-amd64
   curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
   sudo install -m 0755 kubectl /usr/local/bin/kubectl && rm kubectl
   docker info                        # must work from Ubuntu (WSL integration)
   ```
4. **Put the project in the Linux home**, not on `C:` (`/mnt/c/...`). It runs
   faster there and avoids permission and line-ending problems.
   ```bash
   cp /mnt/c/Users/<you>/Downloads/m351-miniproject2.zip ~ && cd ~
   unzip m351-miniproject2.zip && cd m351-miniproject2
   ```
   If you use git, clone it from inside Ubuntu (`.gitattributes` keeps the
   files in Unix format).

### Both of you: check the machine first

```bash
bash scripts/00-check-env.sh
```

This script checks the tools, Docker Desktop, the line endings and, on WSL,
the project location. If any bash script fails with `$'\r': command not found`,
the files got Windows line endings. Fix them with:
`dos2unix scripts/*.sh k8s/*.yaml app/* Makefile`

## Run it

With the scripts (each prints the exact command it runs):

```bash
bash scripts/00-check-env.sh         # check the machine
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

- **Tunnel (macOS and WSL).** With the docker driver, `minikube service --url`
  keeps running and the URL (`http://127.0.0.1:<port>`) works only while it
  runs. The scripts start it in the background and close it at the end. By
  hand, leave it open and use a second terminal. On WSL2 the same URL also
  opens in the Windows browser.
- **Browser vs curl.** `curl` opens a new connection per request, so successive
  requests reach different pods. A browser reuses its connection (keep-alive),
  so refreshing may show the same pod several times in a row.
- **Image pull policy.** The image only exists inside Minikube, so the
  Deployment uses `imagePullPolicy: IfNotPresent` with a fixed tag (`1.0`).
  With `:latest` Kubernetes would try to pull it from Docker Hub and fail.
- **Namespace.** Everything runs in `default`, so the plain commands from the
  assignment (`kubectl get pods`, `minikube service <name> --url`) work without
  `-n` flags.
