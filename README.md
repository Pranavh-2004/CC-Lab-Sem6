# UE23CS351B : Cloud Computing Laboratory

This repository contains code, documentation, configurations, and detailed notes for the laboratory exercises conducted during the sixth semester as part of the Cloud Computing course.

## Repository Overview

The repository is structured into lab folders for hands-on exercises and supplementary materials for course activities.

### Folders

- Lab0: Introductory setup and baseline environment verification tasks.
- Lab1: Foundational cloud service workflows and command-line tooling.
- Lab2: Virtualization and containerization experiments.
- Lab3: Networking, service exposure, and cloud connectivity tasks.
- Lab4: Storage, persistence, and data management exercises.
- Lab5: Orchestration and deployment workflow labs.
- Lab6: Monitoring, logging, and observability activities.
- Lab7: Security, IAM, and access control experiments.
- Lab8: Advanced cloud workflows and integration tasks.
- Portfolio: Basic HTML/CSS portfolio template for web concentration students.

## About the Course

The Cloud Computing laboratory focuses on practical understanding of modern cloud-native systems through deployment, orchestration, automation, and security workflows. The exercises emphasize hands-on setup, debugging, and operational best practices.

## Installation Instructions for macOS

To work on the exercises in this repository, install the following tools:

### Prerequisites

```bash
# Install Homebrew (if not already installed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Core tooling
brew install python3 git
brew install --cask docker
brew install kubectl
brew install minikube
brew install terraform
brew install awscli
```

### Docker & Kubernetes Setup

Most labs use containers and local orchestration environments.

```bash
# Start Docker Desktop
open -a Docker

# Start Minikube
minikube start

# Verify tools
docker --version
kubectl version --client
minikube version
terraform -version
aws --version
```

### Running Lab Exercises

Each lab folder may contain instructions and scripts. A common workflow:

```bash
# Move to a lab folder
cd Lab<X>

# Run Python tasks where applicable
python3 <script_name>.py

# Run containerized tasks where applicable
docker compose up -d
docker ps
docker compose down

# Kubernetes tasks where applicable
kubectl get nodes
kubectl get pods -A
```

## License

This project is licensed under the MIT License. See the `LICENSE` file for details.
