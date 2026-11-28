//// GL-23: slices of a large packet kept in long-lived state. Each slice over
//// 64 bytes keeps the whole packet alive for as long as the state holds it.

import gleam/dict.{type Dict}

pub type Session {
  Session(tokens: Dict(String, BitArray))
}

pub fn remember(session: Session, id: String, packet: BitArray) -> Session {
  case packet {
    <<length:size(16), token:bytes-size(length), _:bytes>> ->
      Session(tokens: dict.insert(session.tokens, id, token))
    _ -> session
  }
}
