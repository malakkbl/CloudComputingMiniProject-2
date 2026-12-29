# Practice: Parts 1 and 2 of the assignment

The guided exercises that come before the project. They are not listed in the
PDF's deliverables. They run the PDF's commands in order and pause after each
step, so you can take screenshots.

Run them from the project root, with Minikube started
(`bash scripts/01-start-cluster.sh`):

```bash
bash practice/part1.sh            # Part 1: Deployment+Service, labels, StatefulSet, DaemonSet
bash practice/part2.sh            # Part 2: CC201 hello-world, imperative/declarative, proxy LB
bash practice/cleanup-practice.sh # remove all practice objects before the project screenshots
```

`PAUSE=0 bash practice/part1.sh` runs a script without stopping between steps.

| File | Purpose |
|------|---------|
| `statefulset.yaml` | Part 1 Task 3 (3 nginx pods, a 1Gi volume each) |
| `daemonset.yaml` | Part 1 Task 4 (one nginx pod per node) |
| `part1.sh` | Part 1 Tasks 1-4 |
| `part2.sh` | Part 2 setup (clone + the PDF's 3 perl patches) and Tasks 1-5 |
| `cleanup-practice.sh` | deletes the practice objects, the StatefulSet volumes included |
| `common-practice.sh` | helpers (reuses `scripts/common.sh`) |
| `.gitignore` | keeps the cloned `CC201/` out of your repo |

Notes:
- The scripts are safe to re-run: objects that already exist are not created twice.
- Deleting a StatefulSet keeps its volumes. The cleanup script deletes them
  (`www-my-statefulset-0..2`).
- Part 2 starts `kubectl proxy` in the background instead of a second
  terminal, and stops it at the end.
