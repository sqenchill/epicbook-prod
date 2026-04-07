# EpicBook Production Deployment — Terraform + Ansible Roles

![Terraform](https://img.shields.io/badge/Terraform-1.5%2B-7B42BC?logo=terraform&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-2.x-EE0000?logo=ansible&logoColor=white)
![Azure](https://img.shields.io/badge/Azure-VM%20%2B%20VNet-0078D4?logo=microsoftazure&logoColor=white)
![CI](https://github.com/sqenchill/epicbook-prod/actions/workflows/ci.yml/badge.svg)

Production-grade deployment of the [EpicBook](https://github.com/pravinmishraaws/theepicbook) web application on Azure — Terraform for infrastructure provisioning and Ansible roles for system baseline, Nginx configuration, and full application deployment.

---

## What This Demonstrates

| Capability | Implementation |
|---|---|
| Role-based Ansible architecture | Three discrete roles: `common`, `nginx`, `epicbook` — each with tasks, handlers, and templates |
| Full application stack automation | MySQL provisioning, schema and seed import, Node.js, npm dependencies, PM2 process management |
| Nginx reverse proxy | Jinja2 template deploys site config; Nginx proxies port 80 to Node.js on port 8080 |
| Group variables | `group_vars/web.yml` defines `app_repo`, `app_dest`, `app_port`, `db_name` — reused across roles |
| SSH hardening | `common` role disables root login and password authentication via `lineinfile` |
| Idempotency | Schema and seed imports guarded with `creates:` — safe to re-run without data duplication |
| Infrastructure as Code | Terraform provisions all Azure resources — no manual console interaction |

---

## Architecture

```
Terraform provisions (terraform/azure/):
  Azure Resource Group  rg-epicbook-prod
  └── Virtual Network   10.0.0.0/16
      └── Subnet        10.0.1.0/24
          ├── NSG        inbound: TCP 22 (SSH), TCP 80 (HTTP)
          ├── NIC + Static Public IP
          └── Ubuntu 22.04 VM (Standard_B2ats_v2)
               └── Key-based SSH, password auth disabled

Ansible configures (ansible/):
  Role: common     apt update/upgrade → baseline packages → SSH hardening
  Role: nginx      install → Jinja2 site config → enable site → remove default
  Role: epicbook   MySQL → Node.js 20 → PM2 → clone repo → npm install → seed DB → start app

Traffic flow:  Browser → Nginx :80 → reverse proxy → Node.js/PM2 :8080
```

---

## Prerequisites

- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) authenticated (`az login`)
- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.5.0
- [Ansible](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html)
- SSH key pair at `~/.ssh/id_rsa_azure`

---

## Usage

### 1. Provision infrastructure

```bash
cd terraform/azure/
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
terraform apply
```

Note the `public_ip` and `admin_user` outputs.

### 2. Update inventory

Edit `ansible/inventory.ini` — replace `<public_ip>` with the output from step 1.

### 3. Set database password

Edit `ansible/group_vars/web.yml` — replace the `db_password` placeholder. For production use Ansible Vault:

```bash
ansible-vault encrypt_string 'yourpassword' --name db_password
```

### 4. Verify SSH access

```bash
ssh azureuser@<public_ip> "hostname"
```

### 5. Run the playbook

```bash
cd ansible/
ansible-playbook -i inventory.ini site.yml
```

Roles run in order: `common` → `nginx` → `epicbook`.

### 6. Verify idempotency

```bash
ansible-playbook -i inventory.ini site.yml
```

A second run should return mostly `ok` and `unchanged` with no failures.

---

## Role Structure

```
ansible/
├── group_vars/
│   └── web.yml                          # app_repo, app_dest, app_port, db_name, db_user
├── inventory.ini                         # replace <public_ip> after terraform apply
├── site.yml                              # role orchestration
└── roles/
    ├── common/
    │   ├── handlers/main.yml             # restart ssh
    │   └── tasks/main.yml               # apt update, packages, SSH hardening
    ├── nginx/
    │   ├── handlers/main.yml             # reload nginx
    │   ├── tasks/main.yml               # install, configure, enable, remove default
    │   └── templates/epicbook.conf.j2   # reverse proxy config (port 80 → app_port)
    └── epicbook/
        ├── handlers/main.yml             # reload nginx
        ├── tasks/main.yml               # MySQL, Node.js, PM2, clone, npm, seed, start
        └── templates/config.json.j2     # database connection config
```

---

## Security Notes

- `db_password` in `group_vars/web.yml` is a placeholder — use Ansible Vault for real credentials
- SSH root login and password authentication are disabled by the `common` role on every deploy
- NSG allows only TCP 22 and TCP 80 inbound
- `terraform.tfvars` and state files are gitignored — no environment-specific values in the repo

---

## Technologies

- **Terraform** — Infrastructure as Code, Azure provider `~> 3.100`
- **Ansible** — Role-based configuration management
- **Azure** — Resource Group, VNet, Subnet, NSG, Public IP, NIC, Ubuntu 22.04 VM
- **Nginx** — Reverse proxy with Jinja2-templated site configuration
- **Node.js 20 + PM2** — Application runtime via NodeSource; PM2 for process management
- **MySQL** — Database provisioned and seeded via Ansible
- **GitHub Actions** — Terraform fmt check + Ansible syntax check on every push
