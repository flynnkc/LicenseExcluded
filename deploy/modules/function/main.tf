resource "oci_functions_application" "function_application" {
  compartment_id = var.compartment_id
  display_name   = "LicenseExcludedApplication"
  subnet_ids     = var.subnet_ids
}

resource "oci_functions_function" "function" {
  application_id = oci_functions_application.function_application.id
  display_name   = "LicenseExcluded"
  memory_in_mbs  = 256

  source_details {
    source_type = "ARCHIVE"

    archive_source_details {
      archive_source_type = "DIRECT_ARCHIVE"
      archive_file        = sensitive(filebase64(var.archive_path))
    }

    runtime_config {
      runtime_config_type    = "FUNCTION_UPDATE"
      functions_runtime_name = "ol9"
    }
  }
}
