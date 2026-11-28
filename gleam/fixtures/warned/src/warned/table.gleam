//// GL-20: a row that can never match, and a comparison that is always true.

pub type Role {
  Admin
  Viewer
}

pub fn can_delete(role: Role, is_owner: Bool) -> Bool {
  case role, is_owner {
    Admin, _ -> True
    Viewer, owner -> owner
    // want-below: Unreachable pattern
    Admin, True -> True
  }
}

pub fn same_tenant(tenant: String) -> Bool {
  // want-below: Redundant comparison
  tenant == tenant
}
