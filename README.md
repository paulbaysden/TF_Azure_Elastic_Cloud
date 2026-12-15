# Boomi Elastic Executions on Azure AKS

Azure port of [TF_AWS_Elastic_Cloud](https://github.com/paulbaysden/TF_AWS_Elastic_Cloud). Initial implementation; not deployment certified.

## Shared runtime storage

Azure NetApp Files is provisioned directly with Terraform: dedicated delegated subnet, account, capacity pool and NFSv4.1 volume. A static RWX PV and prebound runtime-claim PVC expose the volume to Boomi. No Azure Files storage class is used. Monitoring retains Azure Disk CSI. Defaults: Standard service level, 4 TiB pool, 100 GiB volume, root squash enabled. Verify regional availability, quota, NFS permissions and Boomi compatibility before deployment. See DEPLOYMENT_REVIEW.md.

## SSH administration VM

A dedicated Ubuntu VM with a static public IP, key-only SSH and an NSG allowing only api_allowed_cidrs mounts the same ANF volume at /mnt/boomi via persistent systemd automount. Set bastion_ssh_public_key before deployment. Connect using terraform output -raw bastion_ssh_command, then run cloud-init status --wait, ls /mnt/boomi and findmnt /mnt/boomi. Root squash still applies; use the runtime UID/GID for access. The VM does not receive Azure credentials or Boomi tokens. Install Azure CLI/kubectl separately if needed.
