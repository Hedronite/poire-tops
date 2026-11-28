//// Frames on a wire. Each frame is a version byte, a 16-bit channel, a 16-bit
//// payload length, then the payload.

import gleam/bit_array
import gleam/bytes_tree.{type BytesTree}
import gleam/list

/// The largest value a 16-bit field holds: the top channel number, and the
/// longest payload in bytes.
pub const max_field = 65_535

/// A frame that fits the wire. `new` is the only way to build one, so `encode`
/// never meets a channel or a length its fields cannot hold.
pub opaque type Frame {
  Frame(channel: Int, payload: BitArray)
}

pub type FrameError {
  ChannelOutOfRange(Int)
  PayloadNotWholeBytes
  PayloadTooLarge(bytes: Int)
}

pub type DecodeError {
  NotWholeBytes
  TruncatedHeader
  TruncatedPayload(expected_bytes: Int, got_bytes: Int)
  UnsupportedVersion(Int)
}

pub fn new(
  channel channel: Int,
  payload payload: BitArray,
) -> Result(Frame, FrameError) {
  let bytes = bit_array.byte_size(payload)
  let channel_fits = channel >= 0 && channel <= max_field
  let whole_bytes = bit_array.bit_size(payload) == bytes * 8
  case channel_fits, whole_bytes, bytes <= max_field {
    False, _, _ -> Error(ChannelOutOfRange(channel))
    True, False, _ -> Error(PayloadNotWholeBytes)
    True, True, False -> Error(PayloadTooLarge(bytes:))
    True, True, True -> Ok(Frame(channel:, payload:))
  }
}

pub fn channel(frame: Frame) -> Int {
  frame.channel
}

pub fn payload(frame: Frame) -> BitArray {
  frame.payload
}

/// Writes frames into a `BytesTree`. Appending to the tree copies no payload.
pub fn encode(frames: List(Frame)) -> BytesTree {
  use tree, Frame(channel:, payload:) <- list.fold(frames, bytes_tree.new())
  let length = bit_array.byte_size(payload)
  tree
  |> bytes_tree.append(<<1, channel:size(16), length:size(16)>>)
  |> bytes_tree.append(payload)
}

pub fn decode(packet: BitArray) -> Result(List(Frame), DecodeError) {
  decode_loop(packet, [])
}

fn decode_loop(
  remaining: BitArray,
  frames: List(Frame),
) -> Result(List(Frame), DecodeError) {
  case remaining {
    <<>> -> Ok(list.reverse(frames))
    <<
      1,
      channel:size(16),
      length:size(16),
      payload:bytes-size(length),
      rest:bytes,
    >> -> decode_loop(rest, [Frame(channel:, payload:), ..frames])
    <<1, _:size(16), length:size(16), rest:bytes>> ->
      Error(TruncatedPayload(
        expected_bytes: length,
        got_bytes: bit_array.byte_size(rest),
      ))
    <<1, _:bytes>> -> Error(TruncatedHeader)
    <<version, _:bytes>> -> Error(UnsupportedVersion(version))
    _ -> Error(NotWholeBytes)
  }
}
