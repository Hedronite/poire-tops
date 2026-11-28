//// GL-10: an opaque type that guards nothing. Any string becomes a `Sku`,
//// so the wrapper adds a module and three functions and no guarantee.

pub opaque type Sku {
  Sku(String)
}

pub fn new(text: String) -> Sku {
  Sku(text)
}

pub fn to_string(sku: Sku) -> String {
  let Sku(text) = sku
  text
}
