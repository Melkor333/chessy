// Board representation and square-level operations.
// The board is a Dict mapping Square -> Piece for occupied squares.

import chessy/types.{
  type CastlingRights, type Color, type File, type Piece, type PieceKind,
  type Square, A, B, Bishop, Black, C, D, E, F, G, H, King, Knight, Pawn, Piece,
  Queen, Rook, Square, White,
}
import gleam/dict.{type Dict}
import gleam/list
import gleam/option.{type Option, None, Some}

/// A board is a mapping from occupied squares to the pieces on them.
/// Empty squares are simply absent from the dict.
pub type Board =
  Dict(Square, Piece)

/// The complete state of a chess position, sufficient to determine all legal moves.
pub type Position {
  Position(
    board: Board,
    active_color: Color,
    castling_rights: CastlingRights,
    en_passant_target: Option(Square),
    halfmove_clock: Int,
    fullmove_number: Int,
  )
}

/// Creates an empty board with no pieces.
pub fn empty_board() -> Board {
  dict.new()
}

/// Places a piece on a square, replacing any existing piece.
pub fn set_piece(board: Board, square: Square, piece: Piece) -> Board {
  dict.insert(board, square, piece)
}

/// Removes whatever piece is on a square. Returns the board unchanged
/// if the square was already empty.
pub fn remove_piece(board: Board, square: Square) -> Board {
  dict.delete(board, square)
}

/// Returns the piece on a given square, or None if it's empty.
pub fn piece_at(board: Board, square: Square) -> Option(Piece) {
  case dict.get(board, square) {
    Ok(piece) -> Some(piece)
    Error(Nil) -> None
  }
}

/// Returns True if a square is occupied by any piece.
pub fn is_occupied(board: Board, square: Square) -> Bool {
  dict.has_key(board, square)
}

/// Returns True if a square is occupied by a piece of the given color.
pub fn is_occupied_by_color(board: Board, square: Square, color: Color) -> Bool {
  case piece_at(board, square) {
    Some(Piece(_, c)) if c == color -> True
    _ -> False
  }
}

/// Returns True if a square is empty.
pub fn is_empty(board: Board, square: Square) -> Bool {
  !is_occupied(board, square)
}

/// Returns all squares occupied by pieces of a given color.
pub fn squares_by_color(board: Board, color: Color) -> List(Square) {
  board
  |> dict.to_list
  |> list.filter_map(fn(entry) {
    let #(square, piece) = entry
    case piece.color == color {
      True -> Ok(square)
      False -> Error(Nil)
    }
  })
}

/// Returns all squares occupied by a specific piece (kind + color).
pub fn find_pieces(board: Board, kind: PieceKind, color: Color) -> List(Square) {
  board
  |> dict.to_list
  |> list.filter_map(fn(entry) {
    let #(square, piece) = entry
    case piece.kind == kind && piece.color == color {
      True -> Ok(square)
      False -> Error(Nil)
    }
  })
}

/// Returns the square of the king for the given color.
/// Panics if there is no king (invariant violation per the spec).
pub fn king_square(board: Board, color: Color) -> Square {
  let assert [square] = find_pieces(board, King, color)
  square
}

/// Counts the pieces of a given kind and color on the board.
pub fn count_pieces(board: Board, kind: PieceKind, color: Color) -> Int {
  find_pieces(board, kind, color)
  |> list.length
}

/// Returns all pieces on the board as a list of (Square, Piece) tuples.
pub fn all_pieces(board: Board) -> List(#(Square, Piece)) {
  dict.to_list(board)
}

/// Moves a piece from one square to another.
/// If the source square is empty, returns the board unchanged.
/// Any piece on the destination square is captured (replaced).
pub fn move_piece(board: Board, from: Square, to: Square) -> Board {
  case piece_at(board, from) {
    Some(piece) ->
      board
      |> remove_piece(from)
      |> set_piece(to, piece)
    None -> board
  }
}

/// Sets up the standard initial board position.
pub fn initial_board() -> Board {
  empty_board()
  // White pieces
  |> set_piece(Square(A, 1), Piece(Rook, White))
  |> set_piece(Square(B, 1), Piece(Knight, White))
  |> set_piece(Square(C, 1), Piece(Bishop, White))
  |> set_piece(Square(D, 1), Piece(Queen, White))
  |> set_piece(Square(E, 1), Piece(King, White))
  |> set_piece(Square(F, 1), Piece(Bishop, White))
  |> set_piece(Square(G, 1), Piece(Knight, White))
  |> set_piece(Square(H, 1), Piece(Rook, White))
  |> set_piece(Square(A, 2), Piece(Pawn, White))
  |> set_piece(Square(B, 2), Piece(Pawn, White))
  |> set_piece(Square(C, 2), Piece(Pawn, White))
  |> set_piece(Square(D, 2), Piece(Pawn, White))
  |> set_piece(Square(E, 2), Piece(Pawn, White))
  |> set_piece(Square(F, 2), Piece(Pawn, White))
  |> set_piece(Square(G, 2), Piece(Pawn, White))
  |> set_piece(Square(H, 2), Piece(Pawn, White))
  // Black pieces
  |> set_piece(Square(A, 8), Piece(Rook, Black))
  |> set_piece(Square(B, 8), Piece(Knight, Black))
  |> set_piece(Square(C, 8), Piece(Bishop, Black))
  |> set_piece(Square(D, 8), Piece(Queen, Black))
  |> set_piece(Square(E, 8), Piece(King, Black))
  |> set_piece(Square(F, 8), Piece(Bishop, Black))
  |> set_piece(Square(G, 8), Piece(Knight, Black))
  |> set_piece(Square(H, 8), Piece(Rook, Black))
  |> set_piece(Square(A, 7), Piece(Pawn, Black))
  |> set_piece(Square(B, 7), Piece(Pawn, Black))
  |> set_piece(Square(C, 7), Piece(Pawn, Black))
  |> set_piece(Square(D, 7), Piece(Pawn, Black))
  |> set_piece(Square(E, 7), Piece(Pawn, Black))
  |> set_piece(Square(F, 7), Piece(Pawn, Black))
  |> set_piece(Square(G, 7), Piece(Pawn, Black))
  |> set_piece(Square(H, 7), Piece(Pawn, Black))
}

/// Creates the standard starting position.
pub fn initial_position() -> Position {
  Position(
    board: initial_board(),
    active_color: White,
    castling_rights: types.all_castling_rights(),
    en_passant_target: None,
    halfmove_clock: 0,
    fullmove_number: 1,
  )
}

/// Returns all files as a list.
pub fn all_files() -> List(File) {
  [A, B, C, D, E, F, G, H]
}

/// Returns all ranks as a list.
pub fn all_ranks() -> List(Int) {
  [1, 2, 3, 4, 5, 6, 7, 8]
}

/// Returns all 64 squares on the board.
pub fn all_squares() -> List(Square) {
  list.flat_map(all_files(), fn(file) {
    list.map(all_ranks(), fn(rank) { Square(file, rank) })
  })
}
