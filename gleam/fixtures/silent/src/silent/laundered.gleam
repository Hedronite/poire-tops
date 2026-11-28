//// GL-01: an external whose signature the host function does not keep.
//// `os:getenv/1` takes a charlist and returns a charlist or `false`. Called
//// with a Gleam `String` it raises `badarg`; the compiler cannot know.

@external(erlang, "os", "getenv")
pub fn getenv(name: String) -> String
