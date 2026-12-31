terraform {
  required_version = ">= 1.13.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 10.0, < 11.0"
    }
  }
}
