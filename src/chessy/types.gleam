// Core chess types following the Allium specification.
// These are the fundamental value types and enumerations
// that make up the chess domain model.

// ---- Enumerations ----

/// The two sides in chess.
pub type Color {
  White
  Black
}

/// The six kinds of chess pieces.
pub type PieceKind {
  King
  Queen
  Rook
  Bishop
  Knight
  Pawn
}

/// Reasons a game can end in a draw per FIDE rules.
pub type DrawReason {
  Stalemate
  FiftyMoveRule
  ThreefoldRepetition
  InsufficientMaterial
  DeadPosition
}

/// The outcome of a game.
pub type GameOutcome {
  InProgress
  Checkmate(winner: Color)
  Draw(reason: DrawReason)
}

// ---- Value Types ----

/// A file (column) on the chess board, a through h.
pub type File {
  A
  B
  C
  D
  E
  F
  G
  H
}

/// A square on the chess board, identified by file and rank.
/// Rank is 1 through 8.
pub type Square {
  Square(file: File, rank: Int)
}

/// A chess piece with its kind and color.
pub type Piece {
  Piece(kind: PieceKind, color: Color)
}

/// A move from one square to another.
pub type Move {
  Move(from: Square, to: Square)
}

/// Castling availability for both sides.
pub type CastlingRights {
  CastlingRights(
    white_kingside: Bool,
    white_queenside: Bool,
    black_kingside: Bool,
    black_queenside: Bool,
  )
}

// ---- Helper functions ----

/// Returns the opposite color.
pub fn opposite_color(color: Color) -> Color {
  case color {
    White -> Black
    Black -> White
  }
}

/// Converts a file to its zero-based index (A=0, H=7).
pub fn file_to_index(file: File) -> Int {
  case file {
    A -> 0
    B -> 1
    C -> 2
    D -> 3
    E -> 4
    F -> 5
    G -> 6
    H -> 7
  }
}

/// Converts a zero-based index to a file. Returns Error(Nil) for invalid indices.
pub fn file_from_index(index: Int) -> Result(File, Nil) {
  case index {
    0 -> Ok(A)
    1 -> Ok(B)
    2 -> Ok(C)
    3 -> Ok(D)
    4 -> Ok(E)
    5 -> Ok(F)
    6 -> Ok(G)
    7 -> Ok(H)
    _ -> Error(Nil)
  }
}

/// Returns True if the given rank is valid (1-8).
pub fn is_valid_rank(rank: Int) -> Bool {
  rank >= 1 && rank <= 8
}

/// Returns True if the given square is within board bounds.
pub fn is_valid_square(square: Square) -> Bool {
  is_valid_rank(square.rank)
}

/// Creates a square from file index (0-7) and rank (1-8).
/// Returns Error(Nil) if either is out of bounds.
pub fn square_from_indices(file_index: Int, rank: Int) -> Result(Square, Nil) {
  case file_from_index(file_index), is_valid_rank(rank) {
    Ok(file), True -> Ok(Square(file:, rank:))
    _, _ -> Error(Nil)
  }
}

/// Returns castling rights where all castling is available.
pub fn all_castling_rights() -> CastlingRights {
  CastlingRights(
    white_kingside: True,
    white_queenside: True,
    black_kingside: True,
    black_queenside: True,
  )
}

/// Returns castling rights where no castling is available.
pub fn no_castling_rights() -> CastlingRights {
  CastlingRights(
    white_kingside: False,
    white_queenside: False,
    black_kingside: False,
    black_queenside: False,
  )
}

/// Converts a file to its lowercase character representation.
pub fn file_to_string(file: File) -> String {
  case file {
    A -> "a"
    B -> "b"
    C -> "c"
    D -> "d"
    E -> "e"
    F -> "f"
    G -> "g"
    H -> "h"
  }
}

/// Parses a single character into a File. Returns Error(Nil) for invalid input.
pub fn file_from_string(s: String) -> Result(File, Nil) {
  case s {
    "a" -> Ok(A)
    "b" -> Ok(B)
    "c" -> Ok(C)
    "d" -> Ok(D)
    "e" -> Ok(E)
    "f" -> Ok(F)
    "g" -> Ok(G)
    "h" -> Ok(H)
    _ -> Error(Nil)
  }
}
