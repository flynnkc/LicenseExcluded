# License Excluded

This project is intended to manage licenses in [Oracle Cloud Infrastructure](https://www.oracle.com/cloud/) (OCI). Licenses can be either included as a part of the cost of OCI services, or existing licenses can be used with the "Bring Your Own License" option. If you have enough licenses available there is no good reason to select "License Included", but it's a common mistake.

This project switches licensing on select services from License Included to BYOL.

![Business people making it rain money](./images/pexels-pavel-danilyuk.jpg)
[Photo by Pavel Danilyuk](https://www.pexels.com/photo/paper-money-falling-around-the-people-in-business-attire-in-the-office-7654628/)

## Resource Types Supported

- Autonomous Database
- Oracle Base Database
- Exadata Cloud Service VM Clusters
- Exadata Cloud@Customer VM Clusters
- Autonomous VM Clusters
- Cloud Autonomous VM Clusters
- Analytics Cloud Instances
- Oracle Integration Instances

## Architecture

LicenseExcluded runs as a code-only OCI Function. Terraform deploys a ZIP containing the Go executable to OCI's managed Oracle Linux runtime. The function uses its OCI resource principal to access services.

> [!WARNING]
> The old deployment model required pulling a public container image from an external repository. That image is no longer available. If you are troubleshooting an existing deployment, start by redeploying LicenseExcluded as a code-only OCI Function to remove the dependency on the old container image build. Follow the [migration instructions](deploy/README.md#migrate-an-existing-stack).

![Deployment Architecture](./images/deployment-architecture.png)

### Terraform Deployment

See the [deployment guide](deploy/README.md) to build the archive, deploy the stack, or migrate an existing deployment.

### Manual Deployment

1. Run `sh deploy/build-function.sh` from the repository root.
1. Create a Generic x86 OCI Functions application with network access.
1. In the application, choose **Create from archive**, upload `deploy/function.zip`, select **ol9**, and set memory to 256 MB. Leave the handler field empty.
1. Create a Dynamic Group with the function as a member
1. Write Policies to allow the Function to interact with services

    ```text
    Allow dynamic-group ${oci_identity_dynamic_group} to use autonomous-databases in tenancy
    Allow dynamic-group ${oci_identity_dynamic_group} to use autonomous-vmclusters in tenancy
    Allow dynamic-group ${oci_identity_dynamic_group} to use cloud-autonomous-vmclusters in tenancy
    Allow dynamic-group ${oci_identity_dynamic_group} to use cloud-vmclusters in tenancy
    Allow dynamic-group ${oci_identity_dynamic_group} to use integration-instance in tenancy
    Allow dynamic-group ${oci_identity_dynamic_group} to use vmclusters in tenancy
    Allow dynamic-group ${oci_identity_dynamic_group} to manage db-systems in tenancy
    Allow dynamic-group ${oci_identity_dynamic_group} to manage analytics-instance in tenancy where all {request.permission != 'ANALYTICS_INSTANCE_CREATE', request.permission != 'ANALYTICS_INSTANCE_DELETE', request.permission != 'ANALYTICS_INSTANCE_MOVE'}
    ```

1. Set up Resource Scheduler to invoke function on a schedule
1. Write policy allowing Resource Scheduler to invoke Function
