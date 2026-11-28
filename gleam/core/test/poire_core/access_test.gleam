import gleam/list
import poire_core/access.{Admin, Editor, Private, Public, Viewer}

pub fn every_row_of_the_table_test() {
  let rows = [
    #(Admin, Public, False, True),
    #(Admin, Private, False, True),
    #(Editor, Public, False, True),
    #(Editor, Private, True, True),
    #(Editor, Private, False, False),
    #(Viewer, Public, True, False),
    #(Viewer, Private, True, False),
  ]
  use #(role, visibility, owner, expected) <- list.each(rows)
  assert access.can_edit(role, visibility, owner) == expected
}
