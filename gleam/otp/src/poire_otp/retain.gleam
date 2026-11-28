//// Keeping a frame's payload without keeping the packet it came in.

import poire_core/wire.{type Frame}

/// The payload in a binary of its own. A payload matched out of a packet is a
/// sub-binary: it keeps the whole packet alive for as long as it is held.
pub fn keep_payload(frame: Frame) -> BitArray {
  copy(wire.payload(frame))
}

/// How many bytes of binary the frame's payload keeps alive.
pub fn retained_bytes(frame: Frame) -> Int {
  referenced_byte_size(wire.payload(frame))
}

// Both functions take a binary, and a bit string that is not whole bytes makes
// them raise. They stay private and receive only a frame's payload, which
// `wire.new` guarantees is whole bytes.
@external(erlang, "binary", "copy")
fn copy(bytes: BitArray) -> BitArray

@external(erlang, "binary", "referenced_byte_size")
fn referenced_byte_size(bytes: BitArray) -> Int
