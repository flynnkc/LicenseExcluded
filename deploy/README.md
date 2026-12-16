# Deploy LicenseExcluded as a code-only OCI Function

Terraform uploads a ZIP containing a statically linked Linux executable named `func`. The function uses the managed `ol9` runtime with updates applied when the function is updated. [OCI Go archive requirements](https://docs.oracle.com/en-us/iaas/Content/Functions/Tasks/functions-codeonly-go.htm)

## Requirements

- An OCI tenancy subscribed to Ashburn (`us-ashburn-1`).
- Go 1.24 or newer and the `zip` command on the build machine.
- Oracle OCI Terraform provider 9.3.0 or newer. [Provider release notes](https://github.com/oracle/terraform-provider-oci/releases/tag/v9.3.0)

## Build the function archive

From the repository root, run:

```sh
sh deploy/build-function.sh
```

This writes `deploy/function.zip`. Build it before planning and rebuild it when the Go code or dependencies change. Terraform stores the uploaded archive in plan and state files, so keep those files in your protected Terraform storage.

Use `--arch` to match the target OCI Functions application's shape.

| Option | Application shape | Executable paths in ZIP |
| --- | --- | --- |
| `--arch amd64` (default) | `GENERIC_X86`, the shape used by this Terraform stack | `func` |
| `--arch aarch64` | `GENERIC_ARM` | `func` |
| `--arch multi` | `GENERIC_X86_ARM` | `fn-arch-x86/func`, `fn-arch-arm/func` |

Each build replaces `deploy/function.zip` with the selected archive.

## Deploy with Terraform CLI

Copy `deploy/example.tfvars` to `deploy/terraform.tfvars` and enter your tenancy, compartment, and authentication details. Set `region` to your tenancy's home region.

```sh
terraform -chdir=deploy init -upgrade
terraform -chdir=deploy plan -out=tf.plan
terraform -chdir=deploy apply tf.plan
```

### Migrate an existing stack

Use the existing stack's state when you upgrade. OCI requires a new function OCID when you switch deployment models. Review the plan for replacement of `module.function.oci_functions_function.function` and for updates to the scheduler target and dynamic group rule. If your provider plans an in-place update, regenerate the plan with `-replace=module.function.oci_functions_function.function`. Update any callers outside this stack that use the old function OCID or invoke endpoint. [OCI deployment model migration](https://docs.oracle.com/en-us/iaas/Content/Functions/Tasks/functions-codeonly-about.htm)

The existing function name is reused, so scheduled invocations can be interrupted during replacement.

## Deploy with OCI Resource Manager

Build the function archive, then package the stack from the repository root:

```sh
(cd deploy && zip -r ../release-code-only.zip ./*.tf schema.yaml modules function.zip -x '*.DS_Store' '*/.terraform/*')
```

Upload `release-code-only.zip` to Resource Manager as the stack configuration. Select the compartment and run **Plan** and **Apply**. To migrate, update the configuration of the existing stack and review the plan for the changes described above.

## End state

![Deployment Architecture](../images/deployment-architecture.png)

- Functions application and code-only function
- Log group and function invocation log
- Dynamic group and IAM policies
- Resource Scheduler schedule targeting the function
- Virtual cloud network with a private subnet, NAT gateway, service gateway, route table, and security list
