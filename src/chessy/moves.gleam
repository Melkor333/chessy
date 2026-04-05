// Move generation and attack detection.
// Generates all legal moves for a position, handling all piece types,
// castling, en passant, and pawn promotion. Filters out moves that
// leave the king in check.

import chessy/board.{type Board, type Position}
import chessy/types.{
  type CastlingRights, type Color, type Move, type Square, A, B, Bishop, Black,
  C, D, E, F, G, H, King, Knight, Move, Pawn, Piece, Queen, Rook, Square, White,
}
import gleam/list
import gleam/option.{type Option, None, Some}

// ---- Attack detection ----

/// Returns True if the given square is attacked by any piece of the given color.
pub fn is_square_attacked(b: Board, square: Square, by_color: Color) -> Bool {
  // Check all piece types that could attack this square
  is_attacked_by_pawn(b, square, by_color)
  || is_attacked_by_knight(b, square, by_color)
  || is_attacked_by_king(b, square, by_color)
  || is_attacked_by_sliding(b, square, by_color, bishop_directions(), Bishop)
  || is_attacked_by_sliding(b, square, by_color, rook_directions(), Rook)
  || is_attacked_by_sliding(b, square, by_color, queen_directions(), Queen)
}

/// Returns True if the king of the given color is in check.
pub fn is_king_in_check(b: Board, color: Color) -> Bool {
  let king_sq = board.king_square(b, color)
  is_square_attacked(b, king_sq, types.opposite_color(color))
}

// ---- Legal move generation ----

/// Returns all legal moves for the active color in the given position.
/// A legal move is a pseudo-legal move that does not leave the king in check.
pub fn legal_moves(position: Position) -> List(Move) {
  let pseudo = pseudo_legal_moves(position)
  list.filter(pseudo, fn(move) {
    !leaves_king_in_check(position.board, move, position.active_color)
  })
}

/// Returns all pseudo-legal moves (may leave king in check).
fn pseudo_legal_moves(position: Position) -> List(Move) {
  let color = position.active_color
  let b = position.board
  let pieces = board.squares_by_color(b, color)

  let piece_moves =
    list.flat_map(pieces, fn(square) {
      case board.piece_at(b, square) {
        Some(piece) ->
          pseudo_legal_moves_for_piece(
            b,
            square,
            piece,
            position.en_passant_target,
          )
        None -> []
      }
    })

  let castle_moves = castling_moves(b, color, position.castling_rights)

  list.append(piece_moves, castle_moves)
}

/// Generates pseudo-legal moves for a single piece on a given square.
fn pseudo_legal_moves_for_piece(
  b: Board,
  from: Square,
  piece: types.Piece,
  en_passant_target: Option(Square),
) -> List(Move) {
  case piece.kind {
    Pawn -> pawn_moves(b, from, piece.color, en_passant_target)
    Knight -> knight_moves(b, from, piece.color)
    Bishop -> sliding_moves(b, from, piece.color, bishop_directions())
    Rook -> sliding_moves(b, from, piece.color, rook_directions())
    Queen -> sliding_moves(b, from, piece.color, queen_directions())
    King -> king_moves(b, from, piece.color)
  }
}

/// Returns True if making this move would leave the moving side's king in check.
fn leaves_king_in_check(b: Board, move: Move, color: Color) -> Bool {
  // Handle en passant specially: need to remove the captured pawn
  let after = apply_move_to_board(b, move, color)
  is_king_in_check(after, color)
}

/// Applies a move to the board, handling en passant pawn removal and
/// castling rook movement. Does NOT handle promotion (that's separate).
fn apply_move_to_board(b: Board, move: Move, color: Color) -> Board {
  let piece = board.piece_at(b, move.from)
  let b1 = board.move_piece(b, move.from, move.to)

  case piece {
    // En passant capture: remove the captured pawn
    Some(Piece(Pawn, _)) -> {
      let is_ep_capture =
        types.file_to_index(move.from.file) != types.file_to_index(move.to.file)
        && board.is_empty(b, move.to)
      case is_ep_capture {
        True -> {
          let captured_pawn_rank = case color {
            White -> move.to.rank - 1
            Black -> move.to.rank + 1
          }
          board.remove_piece(b1, Square(move.to.file, captured_pawn_rank))
        }
        False -> b1
      }
    }
    // Castling: also move the rook
    Some(Piece(King, _)) -> {
      let file_diff =
        types.file_to_index(move.to.file) - types.file_to_index(move.from.file)
      case file_diff {
        2 -> {
          // Kingside castle
          let rook_from = Square(H, move.from.rank)
          let rook_to = Square(F, move.from.rank)
          board.move_piece(b1, rook_from, rook_to)
        }
        -2 -> {
          // Queenside castle
          let rook_from = Square(A, move.from.rank)
          let rook_to = Square(D, move.from.rank)
          board.move_piece(b1, rook_from, rook_to)
        }
        _ -> b1
      }
    }
    _ -> b1
  }
}

// ---- Pawn moves ----

fn pawn_moves(
  b: Board,
  from: Square,
  color: Color,
  en_passant_target: Option(Square),
) -> List(Move) {
  let direction = pawn_direction(color)
  let start_rank = pawn_start_rank(color)
  let file_idx = types.file_to_index(from.file)

  // Single push
  let single_push = case
    types.square_from_indices(file_idx, from.rank + direction)
  {
    Ok(to) ->
      case board.is_empty(b, to) {
        True -> [Move(from, to)]
        False -> []
      }
    Error(Nil) -> []
  }

  // Double push from starting rank
  let double_push = case from.rank == start_rank {
    True -> {
      let intermediate_rank = from.rank + direction
      let target_rank = from.rank + direction * 2
      case
        types.square_from_indices(file_idx, intermediate_rank),
        types.square_from_indices(file_idx, target_rank)
      {
        Ok(intermediate), Ok(to) ->
          case board.is_empty(b, intermediate) && board.is_empty(b, to) {
            True -> [Move(from, to)]
            False -> []
          }
        _, _ -> []
      }
    }
    False -> []
  }

  // Captures (diagonal)
  let captures =
    [-1, 1]
    |> list.filter_map(fn(file_offset) {
      case
        types.square_from_indices(file_idx + file_offset, from.rank + direction)
      {
        Ok(to) ->
          case board.is_occupied_by_color(b, to, types.opposite_color(color)) {
            True -> Ok(Move(from, to))
            False -> Error(Nil)
          }
        Error(Nil) -> Error(Nil)
      }
    })

  // En passant captures
  let ep_captures = case en_passant_target {
    Some(ep_square) -> {
      let ep_file_idx = types.file_to_index(ep_square.file)
      let file_diff = abs(file_idx - ep_file_idx)
      case file_diff == 1 && from.rank + direction == ep_square.rank {
        True -> [Move(from, ep_square)]
        False -> []
      }
    }
    None -> []
  }

  list.flatten([single_push, double_push, captures, ep_captures])
}

// ---- Knight moves ----

fn knight_moves(b: Board, from: Square, color: Color) -> List(Move) {
  let file_idx = types.file_to_index(from.file)
  knight_offsets()
  |> list.filter_map(fn(offset) {
    let #(df, dr) = offset
    case types.square_from_indices(file_idx + df, from.rank + dr) {
      Ok(to) ->
        case board.is_occupied_by_color(b, to, color) {
          True -> Error(Nil)
          False -> Ok(Move(from, to))
        }
      Error(Nil) -> Error(Nil)
    }
  })
}

// ---- King moves (non-castling) ----

fn king_moves(b: Board, from: Square, color: Color) -> List(Move) {
  let file_idx = types.file_to_index(from.file)
  king_offsets()
  |> list.filter_map(fn(offset) {
    let #(df, dr) = offset
    case types.square_from_indices(file_idx + df, from.rank + dr) {
      Ok(to) ->
        case board.is_occupied_by_color(b, to, color) {
          True -> Error(Nil)
          False -> Ok(Move(from, to))
        }
      Error(Nil) -> Error(Nil)
    }
  })
}

// ---- Sliding piece moves (bishop, rook, queen) ----

fn sliding_moves(
  b: Board,
  from: Square,
  color: Color,
  directions: List(#(Int, Int)),
) -> List(Move) {
  list.flat_map(directions, fn(dir) {
    slide_in_direction(
      b,
      from,
      color,
      dir,
      types.file_to_index(from.file),
      from.rank,
    )
  })
}

fn slide_in_direction(
  b: Board,
  from: Square,
  color: Color,
  direction: #(Int, Int),
  current_file: Int,
  current_rank: Int,
) -> List(Move) {
  let #(df, dr) = direction
  let next_file = current_file + df
  let next_rank = current_rank + dr
  case types.square_from_indices(next_file, next_rank) {
    Error(Nil) -> []
    Ok(to) -> {
      case board.piece_at(b, to) {
        None -> {
          // Empty square: can move here and continue
          [
            Move(from, to),
            ..slide_in_direction(
              b,
              from,
              color,
              direction,
              next_file,
              next_rank,
            )
          ]
        }
        Some(piece) -> {
          case piece.color == color {
            True -> []
            // Friendly piece: blocked
            False -> [Move(from, to)]
            // Enemy piece: can capture but stop
          }
        }
      }
    }
  }
}

// ---- Castling ----

fn castling_moves(b: Board, color: Color, rights: CastlingRights) -> List(Move) {
  let rank = case color {
    White -> 1
    Black -> 8
  }
  let enemy = types.opposite_color(color)

  let king_sq = Square(E, rank)

  // Don't castle while in check
  case is_square_attacked(b, king_sq, enemy) {
    True -> []
    False -> {
      let kingside = case can_castle_kingside(rights, color) {
        True -> {
          let f_sq = Square(F, rank)
          let g_sq = Square(G, rank)
          case
            board.is_empty(b, f_sq)
            && board.is_empty(b, g_sq)
            && !is_square_attacked(b, f_sq, enemy)
            && !is_square_attacked(b, g_sq, enemy)
          {
            True -> [Move(king_sq, g_sq)]
            False -> []
          }
        }
        False -> []
      }

      let queenside = case can_castle_queenside(rights, color) {
        True -> {
          let d_sq = Square(D, rank)
          let c_sq = Square(C, rank)
          let b_sq = Square(B, rank)
          case
            board.is_empty(b, d_sq)
            && board.is_empty(b, c_sq)
            && board.is_empty(b, b_sq)
            && !is_square_attacked(b, d_sq, enemy)
            && !is_square_attacked(b, c_sq, enemy)
          {
            True -> [Move(king_sq, c_sq)]
            False -> []
          }
        }
        False -> []
      }

      list.append(kingside, queenside)
    }
  }
}

fn can_castle_kingside(rights: CastlingRights, color: Color) -> Bool {
  case color {
    White -> rights.white_kingside
    Black -> rights.black_kingside
  }
}

fn can_castle_queenside(rights: CastlingRights, color: Color) -> Bool {
  case color {
    White -> rights.white_queenside
    Black -> rights.black_queenside
  }
}

// ---- Attack checking helpers ----

fn is_attacked_by_pawn(b: Board, square: Square, by_color: Color) -> Bool {
  // Pawns attack diagonally. A white pawn on rank r attacks rank r+1.
  // So if we're checking if `square` is attacked by a white pawn,
  // we look for white pawns on rank-1 (they attack upward).
  let pawn_rank = case by_color {
    White -> square.rank - 1
    Black -> square.rank + 1
  }
  let file_idx = types.file_to_index(square.file)
  [-1, 1]
  |> list.any(fn(offset) {
    case types.square_from_indices(file_idx + offset, pawn_rank) {
      Ok(pawn_sq) -> board.piece_at(b, pawn_sq) == Some(Piece(Pawn, by_color))
      Error(Nil) -> False
    }
  })
}

fn is_attacked_by_knight(b: Board, square: Square, by_color: Color) -> Bool {
  let file_idx = types.file_to_index(square.file)
  knight_offsets()
  |> list.any(fn(offset) {
    let #(df, dr) = offset
    case types.square_from_indices(file_idx + df, square.rank + dr) {
      Ok(knight_sq) ->
        board.piece_at(b, knight_sq) == Some(Piece(Knight, by_color))
      Error(Nil) -> False
    }
  })
}

fn is_attacked_by_king(b: Board, square: Square, by_color: Color) -> Bool {
  let file_idx = types.file_to_index(square.file)
  king_offsets()
  |> list.any(fn(offset) {
    let #(df, dr) = offset
    case types.square_from_indices(file_idx + df, square.rank + dr) {
      Ok(king_sq) -> board.piece_at(b, king_sq) == Some(Piece(King, by_color))
      Error(Nil) -> False
    }
  })
}

fn is_attacked_by_sliding(
  b: Board,
  square: Square,
  by_color: Color,
  directions: List(#(Int, Int)),
  piece_kind: types.PieceKind,
) -> Bool {
  list.any(directions, fn(dir) {
    check_slide_attack(
      b,
      by_color,
      dir,
      types.file_to_index(square.file),
      square.rank,
      piece_kind,
    )
  })
}

fn check_slide_attack(
  b: Board,
  by_color: Color,
  direction: #(Int, Int),
  current_file: Int,
  current_rank: Int,
  piece_kind: types.PieceKind,
) -> Bool {
  let #(df, dr) = direction
  let next_file = current_file + df
  let next_rank = current_rank + dr
  case types.square_from_indices(next_file, next_rank) {
    Error(Nil) -> False
    Ok(sq) -> {
      case board.piece_at(b, sq) {
        None ->
          check_slide_attack(
            b,
            by_color,
            direction,
            next_file,
            next_rank,
            piece_kind,
          )
        Some(piece) -> {
          // Also check for queen since queen combines bishop + rook movement
          piece.color == by_color
          && { piece.kind == piece_kind || piece.kind == Queen }
        }
      }
    }
  }
}

// ---- Direction and offset constants ----

fn knight_offsets() -> List(#(Int, Int)) {
  [
    #(1, 2),
    #(2, 1),
    #(2, -1),
    #(1, -2),
    #(-1, -2),
    #(-2, -1),
    #(-2, 1),
    #(-1, 2),
  ]
}

fn king_offsets() -> List(#(Int, Int)) {
  [#(0, 1), #(1, 1), #(1, 0), #(1, -1), #(0, -1), #(-1, -1), #(-1, 0), #(-1, 1)]
}

fn bishop_directions() -> List(#(Int, Int)) {
  [#(1, 1), #(1, -1), #(-1, -1), #(-1, 1)]
}

fn rook_directions() -> List(#(Int, Int)) {
  [#(0, 1), #(1, 0), #(0, -1), #(-1, 0)]
}

fn queen_directions() -> List(#(Int, Int)) {
  list.append(bishop_directions(), rook_directions())
}

fn pawn_direction(color: Color) -> Int {
  case color {
    White -> 1
    Black -> -1
  }
}

fn pawn_start_rank(color: Color) -> Int {
  case color {
    White -> 2
    Black -> 7
  }
}

fn abs(n: Int) -> Int {
  case n < 0 {
    True -> -n
    False -> n
  }
}
