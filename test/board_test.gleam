import chessy/board
import chessy/types.{
  A, B, Bishop, Black, C, D, E, F, G, H, King, Knight, Pawn, Piece, Queen, Rook,
  Square, White,
}
import gleam/dict
import gleam/list
import gleam/option.{None, Some}
import gleeunit

pub fn main() {
  gleeunit.main()
}

// ---- empty_board ----

pub fn empty_board_test() {
  let b = board.empty_board()
  let assert 0 = dict.size(b)
}

// ---- set_piece / piece_at ----

pub fn set_and_get_piece_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(E, 1), Piece(King, White))
  let assert Some(Piece(King, White)) = board.piece_at(b, Square(E, 1))
}

pub fn piece_at_empty_square_test() {
  let b = board.empty_board()
  let assert None = board.piece_at(b, Square(A, 1))
}

pub fn set_piece_replaces_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(E, 1), Piece(King, White))
    |> board.set_piece(Square(E, 1), Piece(Queen, Black))
  let assert Some(Piece(Queen, Black)) = board.piece_at(b, Square(E, 1))
}

// ---- remove_piece ----

pub fn remove_piece_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(A, 1), Piece(Rook, White))
    |> board.remove_piece(Square(A, 1))
  let assert None = board.piece_at(b, Square(A, 1))
}

pub fn remove_piece_from_empty_test() {
  let b = board.empty_board() |> board.remove_piece(Square(A, 1))
  let assert 0 = dict.size(b)
}

// ---- is_occupied / is_empty ----

pub fn is_occupied_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(E, 4), Piece(Pawn, White))
  let assert True = board.is_occupied(b, Square(E, 4))
  let assert False = board.is_occupied(b, Square(D, 4))
}

pub fn is_empty_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(E, 4), Piece(Pawn, White))
  let assert False = board.is_empty(b, Square(E, 4))
  let assert True = board.is_empty(b, Square(D, 4))
}

// ---- is_occupied_by_color ----

pub fn is_occupied_by_color_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(E, 4), Piece(Pawn, White))
  let assert True = board.is_occupied_by_color(b, Square(E, 4), White)
  let assert False = board.is_occupied_by_color(b, Square(E, 4), Black)
  let assert False = board.is_occupied_by_color(b, Square(D, 4), White)
}

// ---- squares_by_color ----

pub fn squares_by_color_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(A, 1), Piece(Rook, White))
    |> board.set_piece(Square(E, 1), Piece(King, White))
    |> board.set_piece(Square(E, 8), Piece(King, Black))
  let white_squares = board.squares_by_color(b, White)
  let assert 2 = list.length(white_squares)
  let assert True = list.contains(white_squares, Square(A, 1))
  let assert True = list.contains(white_squares, Square(E, 1))
}

// ---- find_pieces ----

pub fn find_pieces_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(A, 2), Piece(Pawn, White))
    |> board.set_piece(Square(B, 2), Piece(Pawn, White))
    |> board.set_piece(Square(A, 7), Piece(Pawn, Black))
  let white_pawns = board.find_pieces(b, Pawn, White)
  let assert 2 = list.length(white_pawns)
  let black_pawns = board.find_pieces(b, Pawn, Black)
  let assert 1 = list.length(black_pawns)
}

// ---- king_square ----

pub fn king_square_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(E, 1), Piece(King, White))
    |> board.set_piece(Square(E, 8), Piece(King, Black))
  let assert Square(E, 1) = board.king_square(b, White)
  let assert Square(E, 8) = board.king_square(b, Black)
}

// ---- count_pieces ----

pub fn count_pieces_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(A, 2), Piece(Pawn, White))
    |> board.set_piece(Square(B, 2), Piece(Pawn, White))
    |> board.set_piece(Square(E, 1), Piece(King, White))
  let assert 2 = board.count_pieces(b, Pawn, White)
  let assert 1 = board.count_pieces(b, King, White)
  let assert 0 = board.count_pieces(b, Queen, White)
}

// ---- move_piece ----

pub fn move_piece_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(E, 2), Piece(Pawn, White))
    |> board.move_piece(Square(E, 2), Square(E, 4))
  let assert None = board.piece_at(b, Square(E, 2))
  let assert Some(Piece(Pawn, White)) = board.piece_at(b, Square(E, 4))
}

pub fn move_piece_captures_test() {
  let b =
    board.empty_board()
    |> board.set_piece(Square(E, 4), Piece(Pawn, White))
    |> board.set_piece(Square(D, 5), Piece(Pawn, Black))
    |> board.move_piece(Square(E, 4), Square(D, 5))
  let assert Some(Piece(Pawn, White)) = board.piece_at(b, Square(D, 5))
  let assert None = board.piece_at(b, Square(E, 4))
}

pub fn move_piece_from_empty_test() {
  let b =
    board.empty_board()
    |> board.move_piece(Square(E, 2), Square(E, 4))
  let assert None = board.piece_at(b, Square(E, 4))
}

// ---- initial_board ----

pub fn initial_board_piece_count_test() {
  let b = board.initial_board()
  let assert 32 = dict.size(b)
}

pub fn initial_board_white_pieces_test() {
  let b = board.initial_board()
  let assert Some(Piece(Rook, White)) = board.piece_at(b, Square(A, 1))
  let assert Some(Piece(Knight, White)) = board.piece_at(b, Square(B, 1))
  let assert Some(Piece(Bishop, White)) = board.piece_at(b, Square(C, 1))
  let assert Some(Piece(Queen, White)) = board.piece_at(b, Square(D, 1))
  let assert Some(Piece(King, White)) = board.piece_at(b, Square(E, 1))
  let assert Some(Piece(Bishop, White)) = board.piece_at(b, Square(F, 1))
  let assert Some(Piece(Knight, White)) = board.piece_at(b, Square(G, 1))
  let assert Some(Piece(Rook, White)) = board.piece_at(b, Square(H, 1))
}

pub fn initial_board_black_pieces_test() {
  let b = board.initial_board()
  let assert Some(Piece(Rook, Black)) = board.piece_at(b, Square(A, 8))
  let assert Some(Piece(Knight, Black)) = board.piece_at(b, Square(B, 8))
  let assert Some(Piece(Bishop, Black)) = board.piece_at(b, Square(C, 8))
  let assert Some(Piece(Queen, Black)) = board.piece_at(b, Square(D, 8))
  let assert Some(Piece(King, Black)) = board.piece_at(b, Square(E, 8))
  let assert Some(Piece(Bishop, Black)) = board.piece_at(b, Square(F, 8))
  let assert Some(Piece(Knight, Black)) = board.piece_at(b, Square(G, 8))
  let assert Some(Piece(Rook, Black)) = board.piece_at(b, Square(H, 8))
}

pub fn initial_board_pawns_test() {
  let b = board.initial_board()
  let assert 8 = board.count_pieces(b, Pawn, White)
  let assert 8 = board.count_pieces(b, Pawn, Black)
  let assert Some(Piece(Pawn, White)) = board.piece_at(b, Square(E, 2))
  let assert Some(Piece(Pawn, Black)) = board.piece_at(b, Square(E, 7))
}

pub fn initial_board_empty_middle_test() {
  let b = board.initial_board()
  let assert None = board.piece_at(b, Square(E, 4))
  let assert None = board.piece_at(b, Square(D, 5))
}

// ---- initial_position ----

pub fn initial_position_test() {
  let pos = board.initial_position()
  let assert White = pos.active_color
  let assert True = pos.castling_rights.white_kingside
  let assert True = pos.castling_rights.white_queenside
  let assert True = pos.castling_rights.black_kingside
  let assert True = pos.castling_rights.black_queenside
  let assert None = pos.en_passant_target
  let assert 0 = pos.halfmove_clock
  let assert 1 = pos.fullmove_number
}

// ---- all_squares ----

pub fn all_squares_count_test() {
  let assert 64 = list.length(board.all_squares())
}

pub fn all_squares_contains_corners_test() {
  let squares = board.all_squares()
  let assert True = list.contains(squares, Square(A, 1))
  let assert True = list.contains(squares, Square(H, 1))
  let assert True = list.contains(squares, Square(A, 8))
  let assert True = list.contains(squares, Square(H, 8))
}

// ---- all_pieces ----

pub fn all_pieces_initial_test() {
  let b = board.initial_board()
  let assert 32 = list.length(board.all_pieces(b))
}
