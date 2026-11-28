import { Ok, Error } from "./gleam.mjs";

// process.env is undefined outside Node-like runtimes, and a missing key reads
// as undefined. Both become Error(Nil); Gleam's Nil is undefined in JavaScript.
export function get_env(name) {
  const value = globalThis.process?.env?.[name];
  return value === undefined ? new Error(undefined) : new Ok(value);
}
