import gleam/bytes_tree
import gleam/list
import poire_core/wire.{
  ChannelOutOfRange, NotWholeBytes, PayloadNotWholeBytes, PayloadTooLarge,
  TruncatedHeader, TruncatedPayload, UnsupportedVersion,
}

fn bytes(count: Int) -> BitArray {
  <<0:size(count * 8)>>
}

fn frame(channel: Int, size: Int) -> wire.Frame {
  let assert Ok(frame) = wire.new(channel:, payload: bytes(size))
  frame
}

pub fn roundtrip_at_every_boundary_test() {
  let frames = {
    use channel <- list.flat_map([0, 1, wire.max_field])
    use size <- list.map([0, 1, 64, 65, wire.max_field])
    frame(channel, size)
  }
  let packet = frames |> wire.encode |> bytes_tree.to_bit_array
  assert wire.decode(packet) == Ok(frames)
}

pub fn new_refuses_what_the_fields_cannot_hold_test() {
  assert wire.new(channel: -1, payload: <<>>) == Error(ChannelOutOfRange(-1))
  assert wire.new(channel: 65_536, payload: <<>>)
    == Error(ChannelOutOfRange(65_536))
  assert wire.new(channel: 0, payload: <<1:size(3)>>)
    == Error(PayloadNotWholeBytes)
  assert wire.new(channel: 0, payload: bytes(65_536))
    == Error(PayloadTooLarge(bytes: 65_536))
}

pub fn accessors_return_what_was_built_test() {
  let assert Ok(built) = wire.new(channel: 7, payload: <<"hi":utf8>>)
  assert wire.channel(built) == 7
  assert wire.payload(built) == <<"hi":utf8>>
}

pub fn a_short_version_one_header_is_truncated_test() {
  assert wire.decode(<<1, 0>>) == Error(TruncatedHeader)
  assert wire.decode(<<1>>) == Error(TruncatedHeader)
}

pub fn a_short_payload_reports_both_lengths_test() {
  assert wire.decode(<<1, 0, 7, 0, 5, 1, 2>>)
    == Error(TruncatedPayload(expected_bytes: 5, got_bytes: 2))
}

pub fn an_unknown_version_is_named_test() {
  assert wire.decode(<<2, 0, 0, 0, 0>>) == Error(UnsupportedVersion(2))
}

pub fn input_that_is_not_whole_bytes_is_refused_test() {
  assert wire.decode(<<1:size(3)>>) == Error(NotWholeBytes)
}

pub fn an_empty_packet_holds_no_frames_test() {
  assert wire.decode(<<>>) == Ok([])
}

pub fn a_bad_frame_after_a_good_one_fails_the_packet_test() {
  let good = [frame(3, 2)] |> wire.encode |> bytes_tree.to_bit_array
  assert wire.decode(<<good:bits, 9>>) == Error(UnsupportedVersion(9))
}
