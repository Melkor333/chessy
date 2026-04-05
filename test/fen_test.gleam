import chessy/board
import chessy/fen
import chessy/types.{
  A, Black, C, D, E, H, King, Pawn, Piece, Queen, Rook, Square, White,
}
import gleam/dict
import gleam/option.{None, Some}
import gleeunit

pub fn main() {
  gleeunit.main()
}

// ---- parse: starting position ----

pub fn parse_starting_position_test() {
  let assert Ok(pos) = fen.parse(fen.starting_fen)
  let assert White = pos.active_color
  let assert 0 = pos.halfmove_clock
  let assert 1 = pos.fullmove_number
  let assert None = pos.en_passant_target
  let assert True = pos.castling_rights.white_kingside
  let assert True = pos.castling_rights.white_queenside
  let assert True = pos.castling_rights.black_kingside
  let assert True = pos.castling_rights.black_queenside
  let assert 32 = dict.size(pos.board)
}

pub fn parse_starting_position_pieces_test() {
  let assert Ok(pos) = fen.parse(fen.starting_fen)
  let assert Some(Piece(King, White)) = board.piece_at(pos.board, Square(E, 1))
  let assert Some(Piece(King, Black)) = board.piece_at(pos.board, Square(E, 8))
  let assert Some(Piece(Queen, White)) = board.piece_at(pos.board, Square(D, 1))
  let assert Some(Piece(Pawn, White)) = board.piece_at(pos.board, Square(E, 2))
  let assert Some(Piece(Pawn, Black)) = board.piece_at(pos.board, Square(E, 7))
}

// ---- parse: custom positions ----

pub fn parse_sicilian_defense_test() {
  // After 1. e4 c5
  let assert Ok(pos) =
    fen.parse("rnbqkbnr/pp1ppppp/8/2p5/4P3/8/PPPP1PPP/RNBQKBNR w KQkq c6 0 2")
  let assert White = pos.active_color
  let assert Some(Square(C, 6)) = pos.en_passant_target
  let assert 0 = pos.halfmove_clock
  let assert 2 = pos.fullmove_number
  let assert Some(Piece(Pawn, Black)) = board.piece_at(pos.board, Square(C, 5))
  let assert Some(Piece(Pawn, White)) = board.piece_at(pos.board, Square(E, 4))
}

pub fn parse_no_castling_test() {
  let assert Ok(pos) =
    fen.parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")
  let assert False = pos.castling_rights.white_kingside
  let assert False = pos.castling_rights.white_queenside
  let assert False = pos.castling_rights.black_kingside
  let assert False = pos.castling_rights.black_queenside
}

pub fn parse_partial_castling_test() {
  let assert Ok(pos) =
    fen.parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR b Kq - 5 10")
  let assert Black = pos.active_color
  let assert True = pos.castling_rights.white_kingside
  let assert False = pos.castling_rights.white_queenside
  let assert False = pos.castling_rights.black_kingside
  let assert True = pos.castling_rights.black_queenside
  let assert 5 = pos.halfmove_clock
  let assert 10 = pos.fullmove_number
}

pub fn parse_endgame_position_test() {
  // King and rook vs king
  let assert Ok(pos) = fen.parse("8/8/8/8/8/8/4K3/R3k3 w - - 0 1")
  let assert 3 = dict.size(pos.board)
  let assert Some(Piece(King, White)) = board.piece_at(pos.board, Square(E, 2))
  let assert Some(Piece(Rook, White)) = board.piece_at(pos.board, Square(A, 1))
  let assert Some(Piece(King, Black)) = board.piece_at(pos.board, Square(E, 1))
}

// ---- parse: error cases ----

pub fn parse_invalid_field_count_test() {
  let assert Error(fen.InvalidFieldCount) = fen.parse("rnbqkbnr w KQkq - 0")
  let assert Error(fen.InvalidFieldCount) = fen.parse("")
}

pub fn parse_invalid_active_color_test() {
  let assert Error(fen.InvalidActiveColor) =
    fen.parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR x KQkq - 0 1")
}

pub fn parse_invalid_castling_test() {
  let assert Error(fen.InvalidCastlingRights) =
    fen.parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w XYZ - 0 1")
}

pub fn parse_invalid_en_passant_test() {
  let assert Error(fen.InvalidEnPassantSquare) =
    fen.parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq z9 0 1")
}

pub fn parse_invalid_halfmove_test() {
  let assert Error(fen.InvalidHalfmoveClock) =
    fen.parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - -1 1")
}

pub fn parse_invalid_fullmove_test() {
  let assert Error(fen.InvalidFullmoveNumber) =
    fen.parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 0")
}

pub fn parse_invalid_board_too_few_ranks_test() {
  let assert Error(fen.InvalidBoardLayout) =
    fen.parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP w KQkq - 0 1")
}

// ---- to_string: round-trip ----

pub fn to_string_starting_position_test() {
  let assert Ok(pos) = fen.parse(fen.starting_fen)
  let assert "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" =
    fen.to_string(pos)
}

pub fn to_string_roundtrip_sicilian_test() {
  let input = "rnbqkbnr/pp1ppppp/8/2p5/4P3/8/PPPP1PPP/RNBQKBNR w KQkq c6 0 2"
  let assert Ok(pos) = fen.parse(input)
  let assert "rnbqkbnr/pp1ppppp/8/2p5/4P3/8/PPPP1PPP/RNBQKBNR w KQkq c6 0 2" =
    fen.to_string(pos)
}

pub fn to_string_roundtrip_no_castling_test() {
  let input = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1"
  let assert Ok(pos) = fen.parse(input)
  let assert "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1" =
    fen.to_string(pos)
}

pub fn to_string_roundtrip_endgame_test() {
  let input = "8/8/8/8/8/8/4K3/R3k3 w - - 0 1"
  let assert Ok(pos) = fen.parse(input)
  let assert "8/8/8/8/8/8/4K3/R3k3 w - - 0 1" = fen.to_string(pos)
}

pub fn to_string_roundtrip_partial_castling_test() {
  let input = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR b Kq - 5 10"
  let assert Ok(pos) = fen.parse(input)
  let assert "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR b Kq - 5 10" =
    fen.to_string(pos)
}

// ---- parse_square_string / square_to_string ----

pub fn parse_square_string_valid_test() {
  let assert Ok(Square(E, 4)) = fen.parse_square_string("e4")
  let assert Ok(Square(A, 1)) = fen.parse_square_string("a1")
  let assert Ok(Square(H, 8)) = fen.parse_square_string("h8")
}

pub fn parse_square_string_invalid_test() {
  let assert Error(Nil) = fen.parse_square_string("i1")
  let assert Error(Nil) = fen.parse_square_string("a0")
  let assert Error(Nil) = fen.parse_square_string("a9")
  let assert Error(Nil) = fen.parse_square_string("")
}

pub fn square_to_string_test() {
  let assert "e4" = fen.square_to_string(Square(E, 4))
  let assert "a1" = fen.square_to_string(Square(A, 1))
  let assert "h8" = fen.square_to_string(Square(H, 8))
}

// ---- initial_position matches parse of starting fen ----

pub fn initial_position_matches_starting_fen_test() {
  let assert Ok(from_fen) = fen.parse(fen.starting_fen)
  let from_fn = board.initial_position()
  let assert True = fen.to_string(from_fen) == fen.to_string(from_fn)
}
