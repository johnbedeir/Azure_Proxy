# Learn Reverse Proxies (Azure)

<img src=cover.png>

This project exists to teach **what a reverse proxy does** and **why** people put one in front of an application—using a deliberately small setup you can deploy and poke at.

You are not here to memorize Terraform. You _are_ here to see: one machine faces the internet, another machine runs the app in private, and **NGINX** is the single front door that forwards browser and API traffic to the backend.

---

## What a reverse proxy is

A **reverse proxy** sits **in front of** your app. Clients talk to the proxy; the proxy opens a second connection to your app and passes the request through.

In this repo, **NGINX** listens on port **80** on a **public** Azure VM. Your app runs on another VM in a **private** subnet and listens on **3000**. From the outside, users only ever hit the proxy URL. They do not connect to the backend’s IP directly—by design.

```text
Internet  →  NGINX (public VM :80)  →  Node app (private VM :3000)
```

That pattern shows up everywhere: hiding internal hosts, having one TLS termination point, routing paths to different services, rate limits, auth at the edge, etc. This demo keeps it to one path: **HTTP in, proxy_pass to the private app.**

---

## What you should understand after you run it

1. **The proxy is the only public entry** — Your browser uses the proxy’s **public IP** (and port 80). That matches how many systems expose apps without giving every server a public address.

2. **The backend is intentionally not internet-facing** — It has **no** public IP. So “reach my app” means “go through NGINX,” not “connect straight to port 3000 on the internet.”

3. **Network security groups mirror the story** — The backend allows port **3000** only from an **Application Security Group** attached to the **proxy** NIC, not from `Internet`. That enforces the same rule as the architecture: only the proxy may talk to the app on that port.

4. **`proxy_pass` is the core NGINX idea** — Config on the proxy forwards `/` to `http://<private-backend-ip>:3000`. Headers like `Host` and `X-Real-IP` are the usual knobs so the backend knows something about the original client.

Optional: SSH into the **proxy** VM and inspect `/etc/nginx/conf.d/backend_proxy.conf` to connect the tutorial to real files.

---

## Project layout

```text
Azure_Proxy/
├── README.md                  # This guide
├── assets/                    # Optional images for this guide
└── terraform/
    ├── *.tf                   # VNet, NAT, NSGs, ASG, VMs, outputs
    ├── terraform.tfvars.example
    └── templates/             # First-boot scripts (Ubuntu 22.04)
        ├── backend_user_data.sh
        └── proxy_user_data.sh.tftpl
```

## What Terraform builds

- **Resource group** and **virtual network** (`10.0.0.0/16`)
- **Public subnet** (`10.0.1.0/24`) — NGINX proxy with a **standard public IP**
- **Private subnet** (`10.0.2.0/24`) — Node backend (no public IP)
- **NAT Gateway** — private subnet can reach the internet (packages on boot)
- **Network security groups** — proxy: HTTP (80) + SSH (22); backend: port **3000** only from the **application security group** used by the proxy NIC
- **Application Security Group** — identifies the proxy so the backend NSG can allow **3000/tcp** from the proxy only (same idea as referencing the proxy security group on AWS)
- **Two Linux VMs** (Ubuntu 22.04) — proxy (public IP) + backend (private only)

---

## Run it on Azure (Terraform)

Infrastructure code lives in `terraform/`. Authentication uses the **Azure CLI** (`az login`) or service principal environment variables—do not commit secrets; subscription and tenant defaults are provided in `terraform.tfvars.example` (aligned with `Azure_Cross_Platform/terraform.tfvars` for this workspace).

**Requirements:** Terraform `>= 1.5`, an Azure subscription, and permission to create networks and VMs (e.g. Contributor on the subscription or resource group).

**SSH is optional:** set `ssh_public_key` in `terraform.tfvars` if you want key-based SSH to the proxy VM. If you omit it, Terraform generates a **random password** for the admin user on both VMs; retrieve it with `terraform output -raw proxy_admin_password` (treat it as sensitive).

```bash
az login
az account set --subscription "<your-subscription-id>"

cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edit terraform.tfvars if needed: subscription_id, tenant_id, location, optional ssh_public_key, ssh_cidr

cd terraform
terraform init
terraform apply
```

Wait **2–3 minutes** after VMs boot (packages and services install), then:

```bash
curl "http://$(terraform output -raw proxy_public_ip)"
```

You should see: `Hello from private backend`.

In a browser, use the same address as `curl`: **`http://`** plus the IP from `terraform output -raw proxy_public_ip` (this stack only serves **HTTP** on port 80, so the browser may show “Not secure,” which is normal for plain HTTP).

Below: the same URL in a browser, hitting the **public proxy VM** from your machine. The bar may show **Not secure** (plain HTTP on port 80), and the page confirms NGINX on the edge VM is serving over the network.

![Browser: `http://<proxy public IP>` — public proxy VM reachable; NGINX responding (Not secure is expected for HTTP)](assets/browser-success.png)

Use **`terraform output -raw proxy_public_ip`** each time—the IP can change if Terraform replaces the public IP resource.

**If port 80 is “connection refused”:** Wait 2–3 minutes for cloud-init; curl **`terraform output -raw proxy_public_ip`**. Then **`terraform apply`** so the **proxy VM is recreated** with the latest bootstrap (custom data runs only on first boot). **Terraform `templatefile` caveat:** nginx variables must appear as **`$host`**, **`$scheme`**, etc., in the _rendered_ script—the `.tftpl` file escapes them as **`$$host`** so Terraform does not eat the **`$`**.

**Sanity-check the lesson:** That response is produced by the **private** Node process, but you never addressed it by a public IP—you went through **NGINX**.

When you are done experimenting:

```bash
terraform destroy
```

This stack uses a **NAT Gateway** so the private VM can bootstrap; it has ongoing cost until you destroy it. See [Azure Virtual Network NAT pricing](https://azure.microsoft.com/pricing/details/virtual-network/).

---
