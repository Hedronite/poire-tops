//// Who may edit a document. Three facts decide it, so one table holds it.

pub type Role {
  Admin
  Editor
  Viewer
}

pub type Visibility {
  Public
  Private
}

/// The compiler checks this table: a missing row fails the build, and a row
/// that can never match is a warning.
pub fn can_edit(role: Role, visibility: Visibility, is_owner: Bool) -> Bool {
  case role, visibility, is_owner {
    Admin, _, _ -> True
    Editor, Public, _ -> True
    Editor, Private, owner -> owner
    Viewer, _, _ -> False
  }
}
