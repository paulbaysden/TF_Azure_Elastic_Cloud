# Boomi Elastic Executions on Azure AKS

Azure port of [TF_AWS_Elastic_Cloud](https://github.com/paulbaysden/TF_AWS_Elastic_Cloud). Initial implementation; not deployment certified.

## Shared runtime storage

Azure NetApp Files is provisioned directly with Terraform: dedicated delegated subnet, account, capacity pool and NFSv4.1 volume. A static RWX PV and prebound runtime-claim PVC expose the volume to Boomi. No Azure Files storage class is used. Monitoring retains Azure Disk CSI. Defaults: Standard service level, 4 TiB pool, 100 GiB volume, root squash enabled. Verify regional availability, quota, NFS permissions and Boomi compatibility before deployment. See DEPLOYMENT_REVIEW.md.
