# Import repositories managed in the former Terraform Cloud state.
import {
  for_each = local.repositories

  to = module.repositories[each.key].github_repository.repo
  id = each.key
}
