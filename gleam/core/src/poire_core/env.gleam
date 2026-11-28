//// Reading the process environment on either target.

/// Reads an environment variable: `Error(Nil)` when it is not set.
///
/// Each target has its own implementation, and each shim converts the host's
/// answer into the `Result` the signature promises. The compiler trusts an
/// external's signature without checking it, so the shim is where the
/// promise is kept.
@external(erlang, "poire_core_ffi", "get_env")
@external(javascript, "../poire_core_ffi.mjs", "get_env")
pub fn get(name: String) -> Result(String, Nil)
