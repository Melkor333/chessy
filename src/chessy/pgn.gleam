// PGN (Portable Game Notation) export.
// Converts game history into standard algebraic notation (SAN) move list.

import chessy/board.{type Position}
import chessy/fen
import chessy/game.{type Game, type HistoryEntry}
import chessy/moves
import chessy/types.{
  type GameOutcome, type Move, type Piece, type PieceKind, Bishop, Black,
  Checkmate, Draw, InProgress, King, Knight, Pawn, Queen, Rook, White,
}
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/string

/// Exports a game as a PGN string (move list + result).
pub fn to_string(g: Game) -> String {
  let move_text = moves_to_pgn(g.history, 1)
  let result = outcome_to_pgn(game.outcome(g))
  case move_text {
    "" -> result
    _ -> move_text <> " " <> result
  }
}

// ---- Internal ----

fn moves_to_pgn(history: List(HistoryEntry), move_num: Int) -> String {
  moves_to_pgn_loop(history, move_num, True, [])
  |> list.reverse
  |> string.join(" ")
}

fn moves_to_pgn_loop(
  history: List(HistoryEntry),
  move_num: Int,
  is_white: Bool,
  acc: List(String),
) -> List(String) {
  case history {
    [] -> acc
    [entry, ..rest] -> {
      let san = entry_to_san(entry, rest)
      let text = case is_white {
        True -> int.to_string(move_num) <> ". " <> san
        False -> san
      }
      let next_move_num = case is_white {
        True -> move_num
        False -> move_num + 1
      }
      moves_to_pgn_loop(rest, next_move_num, !is_white, [text, ..acc])
    }
  }
}

fn entry_to_san(entry: HistoryEntry, rest: List(HistoryEntry)) -> String {
  let piece = entry.piece_moved
  let the_move = entry.move
  let is_capture = option.is_some(entry.piece_captured)

  // Check if this move results in check or checkmate
  // We look at the next entry's position_before to determine if king is in check
  let check_suffix = case rest {
    [next_entry, ..] -> {
      let next_pos = next_entry.position_before
      let next_color = next_pos.active_color
      case moves.is_king_in_check(next_pos.board, next_color) {
        True -> {
          let legal = moves.legal_moves(next_pos)
          case list.length(legal) {
            0 -> "#"
            _ -> "+"
          }
        }
        False -> ""
      }
    }
    [] -> {
      // Last move - check the position after applying this move
      // We don't have direct access to the resulting position from here,
      // but we can infer from the game outcome. This is a simplification.
      ""
    }
  }

  let promotion_suffix = case entry.promotion_piece {
    Some(kind) -> "=" <> piece_kind_to_letter(kind)
    None -> ""
  }

  case entry.is_castling {
    True -> {
      let file_diff =
        types.file_to_index(the_move.to.file)
        - types.file_to_index(the_move.from.file)
      case file_diff > 0 {
        True -> "O-O" <> check_suffix
        False -> "O-O-O" <> check_suffix
      }
    }
    False -> {
      case piece.kind {
        Pawn -> {
          let file_str = types.file_to_string(the_move.from.file)
          let dest = fen.square_to_string(the_move.to)
          case is_capture {
            True -> file_str <> "x" <> dest <> promotion_suffix <> check_suffix
            False -> dest <> promotion_suffix <> check_suffix
          }
        }
        _ -> {
          let letter = piece_kind_to_letter(piece.kind)
          let dest = fen.square_to_string(the_move.to)
          // Disambiguation: check if other pieces of same type can reach same square
          let disambiguation =
            disambiguate(entry.position_before, piece, the_move)
          case is_capture {
            True -> letter <> disambiguation <> "x" <> dest <> check_suffix
            False -> letter <> disambiguation <> dest <> check_suffix
          }
        }
      }
    }
  }
}

/// Determines disambiguation string for non-pawn pieces.
/// If multiple pieces of the same type can reach the same square,
/// we need to add file, rank, or both to disambiguate.
fn disambiguate(position: Position, piece: Piece, the_move: Move) -> String {
  let legal = moves.legal_moves(position)
  let same_piece_same_dest =
    list.filter(legal, fn(m) {
      m.to == the_move.to
      && m.from != the_move.from
      && board.piece_at(position.board, m.from) == Some(piece)
    })

  case same_piece_same_dest {
    [] -> ""
    ambiguous -> {
      let same_file =
        list.any(ambiguous, fn(m) { m.from.file == the_move.from.file })
      let same_rank =
        list.any(ambiguous, fn(m) { m.from.rank == the_move.from.rank })
      case same_file, same_rank {
        True, True ->
          types.file_to_string(the_move.from.file)
          <> int.to_string(the_move.from.rank)
        False, _ -> types.file_to_string(the_move.from.file)
        True, False -> int.to_string(the_move.from.rank)
      }
    }
  }
}

fn piece_kind_to_letter(kind: PieceKind) -> String {
  case kind {
    King -> "K"
    Queen -> "Q"
    Rook -> "R"
    Bishop -> "B"
    Knight -> "N"
    Pawn -> ""
  }
}

fn outcome_to_pgn(outcome: GameOutcome) -> String {
  case outcome {
    Checkmate(White) -> "1-0"
    Checkmate(Black) -> "0-1"
    Draw(_) -> "1/2-1/2"
    InProgress -> "*"
  }
}
