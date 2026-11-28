import gleam/bit_array
import gleam/bytes_tree
import gleam/list
import poire_core/wire
import poire_otp/retain

fn frame(size: Int) -> wire.Frame {
  let assert Ok(frame) = wire.new(channel: 1, payload: <<0:size(size * 8)>>)
  frame
}

/// One frame of `size` bytes, then twenty full ones: about 1.3 MB in one binary.
fn packet(size: Int) -> BitArray {
  [frame(size), ..list.repeat(frame(wire.max_field), 20)]
  |> wire.encode
  |> bytes_tree.to_bit_array
}

fn first_frame(packet: BitArray) -> wire.Frame {
  let assert Ok([first, ..]) = wire.decode(packet)
  first
}

pub fn a_payload_over_64_bytes_keeps_the_whole_packet_alive_test() {
  let packet = packet(65)
  assert retain.retained_bytes(first_frame(packet))
    == bit_array.byte_size(packet)
}

pub fn a_payload_of_64_bytes_or_fewer_is_copied_by_the_match_test() {
  assert retain.retained_bytes(first_frame(packet(64))) == 64
  assert retain.retained_bytes(first_frame(packet(10))) == 10
}

pub fn a_kept_payload_holds_only_its_own_bytes_test() {
  let first = first_frame(packet(100))
  let assert Ok(kept) =
    wire.new(channel: 1, payload: retain.keep_payload(first))
  assert retain.retained_bytes(kept) == 100
}

pub fn concat_of_one_slice_is_not_a_copy_test() {
  let packet = packet(100)
  let first = first_frame(packet)
  let assert Ok(concatenated) =
    wire.new(channel: 1, payload: bit_array.concat([wire.payload(first)]))
  assert retain.retained_bytes(concatenated) == bit_array.byte_size(packet)
}
