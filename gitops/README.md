# GitOps Delivery Pipeline

Git as the single source of truth for a Kubernetes (kubeadm) cluster in my home lab.

Every change goes through a pull request, is validated by GitHub Actions, and after merge is applied to the cluster by a self-hosted runner. Secrets are encrypted in the repo, drift is detected on a schedule, and the goal is that the whole setup can be rebuilt from this folder.

> Work in progress. The [status](#status) section shows what exists today and what is planned.

## Goals

- Declarative cluster state: manifests in Git, not commands typed into a terminal
- Automated validation on every pull request
- Least-privilege deployment: the pipeline can only touch its own namespace
- Encrypted secrets committed alongside the manifests
- Scheduled drift detection between Git and the cluster
- A documented, repeatable rebuild

## Stack

| Area | Choice |
|---|---|
| Cluster | kubeadm, Kubernetes 1.30 (1 control plane, 3 workers) |
| CI/CD | GitHub Actions, with a self-hosted runner for deploys |
| Validation | yamllint, kubeconform, gitleaks, Trivy (config scan) |
| Secrets | SOPS + age |
| Ingress | Traefik (existing, to be adopted into Git) |
| Backups | Databasus writing to MinIO |
| Remote access | Twingate, with WireGuard as an independent fallback |

Argo CD is intentionally not used for now. Delivery is push-based through GitHub Actions, with a scheduled drift-check workflow to catch manual changes. Argo CD may be evaluated later for pull-based reconciliation.

## Repository layout

```text
Home-Lab/
  .github/workflows/
    gitops-pr-checks.yml     # validation workflow (lives at repo root, scoped by paths)
  GitOps/
    .yamllint                # linter rules
    platform/
      rbac/
        namespace.yaml       # gitops-lab namespace
        serviceaccount.yaml  # ci-deployer identity
        rolebinding.yaml     # admin role in gitops-lab only
```

GitHub only reads workflows from the repository root, so the workflow lives in `.github/workflows/` and is limited to this folder with a `paths` filter. New folders (`apps/`, `clusters/`, `secrets/`, `docs/`) are added when their first real file is.

## How the PR checks work

The `gitops-pr-checks` workflow runs on pull requests, and on pushes to `main`, only when something under `GitOps/` or the workflow file itself changes.

- Runs on GitHub-hosted `ubuntu-latest`, so nothing touches the cluster
- Uses `permissions: contents: read`, which limits the automatic `GITHUB_TOKEN` to reading repository contents. Any scope not listed is set to none, so a compromised action could not push commits or alter workflows
- Lints all YAML with yamllint using the rules in `GitOps/.yamllint`
- Validates manifests against the Kubernetes 1.30 API schemas with kubeconform in strict mode, so unknown or misspelled fields fail the check
- Scans the full git history for committed secrets with gitleaks, with findings redacted in the public log
- Scans manifests for misconfigurations with Trivy (HIGH and CRITICAL fail the check), installed as a pinned, checksum-verified binary

## Running the checks locally

CI runs these checks on every pull request. Run them first to catch problems before pushing. The workflow file pins the tool versions, so keep your local versions in line with it.

Install yamllint with `pip install yamllint`, and get the `kubeconform`, `trivy` and `gitleaks` binaries from their GitHub releases pages.

From the repository root:

```bash
# YAML lint, schema validation and misconfiguration scan (run inside GitOps/)
(cd GitOps \
  && yamllint . \
  && kubeconform -strict -summary -kubernetes-version 1.30.0 platform \
  && trivy config --severity HIGH,CRITICAL --exit-code 1 .)

# secret scan over the full git history (run from the repo root)
gitleaks detect --source . --redact -v
```

If you change the workflow file itself, also check it for tabs, trailing spaces and syntax errors:

```bash
grep -nP '\t| +$' .github/workflows/gitops-pr-checks.yml
yamllint -d relaxed .github/workflows/gitops-pr-checks.yml
```

The second command warns about line length on the long `curl` lines, which is expected.

## Bootstrap policy

A pipeline cannot create its own namespace and permissions, because it has none until they exist. Bootstrap objects are therefore applied by hand once, from a local clone of this repo, and everything after that goes through the pipeline.

```bash
kubectl apply --dry-run=server -f GitOps/platform/rbac/
kubectl apply -f GitOps/platform/rbac/
```

Manifests are never applied straight from a raw GitHub URL, because that runs whatever is at the URL at that moment with no review step.

## Security model

This repository is public, so the deployment side is designed with that in mind. The runner and deploy workflow are not set up yet, so the points below describe the intended design:

- Pull requests from forks never reach the runner. Fork workflows require approval, and the deploy workflow triggers only on pushes to `main` and manual dispatch, never on `pull_request`
- The deploy job uses a GitHub Environment with a required reviewer
- PR checks run on GitHub-hosted runners. Only the deploy job uses the self-hosted runner
- The runner holds a kubeconfig for a limited ServiceAccount that has admin rights in the `gitops-lab` namespace only. The credential stays on the runner host and is never stored in GitHub Secrets
- Secrets are committed only as SOPS-encrypted files. The age private key is never committed
- No hostnames or addresses of private infrastructure are committed

## Access model

The pipeline never uses cluster-admin credentials. It deploys as a dedicated ServiceAccount, `ci-deployer`, in the `gitops-lab` namespace. A RoleBinding grants that account the built-in `admin` role inside that namespace only, so a compromised runner can affect one namespace, not the cluster. Cluster-wide objects (CRDs, ingress controller) are bootstrapped separately by hand.

## Status

- [x] `gitops-lab` namespace manifest, applied once as the bootstrap step
- [x] yamllint PR check
- [x] kubeconform PR check
- [x] gitleaks PR check
- [x] Trivy config scan
- [ ] SOPS + age for secrets
- [x] `ci-deployer` ServiceAccount and RoleBinding manifests
- [ ] RBAC bootstrap applied to the cluster, scoping verified with `kubectl auth can-i`
- [ ] Self-hosted runner, hardened for a public repository
- [ ] Deploy workflow with smoke test and notification
- [ ] Adopt existing Traefik into Git, add cert-manager
- [ ] MinIO and Uptime Kuma deployed through the pipeline
- [ ] Databasus adopted into Git with a MinIO backup target
- [ ] Nightly drift-check workflow
- [ ] Architecture diagram and rebuild runbook

## Lessons learned

- YAML does not allow tab characters for indentation. A workflow with tabs is rejected by GitHub as an invalid workflow file before any job runs. Check with `grep -nP '\t' file`
- Do not merge a pull request while its checks are red
- Run the linter locally before pushing
