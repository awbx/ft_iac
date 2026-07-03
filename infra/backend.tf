terraform {
  cloud {
    organization = "REPLACE-ME"

    workspaces {
      name = "ft-iac"
    }
  }
}
