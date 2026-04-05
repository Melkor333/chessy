// The Game module: the main public API for the chess engine.
// Every operation returns a new Game value; the input is never modified.
// This implements the Allium spec's Game entity, HistoryEntry,
// and all rules (ApplyMove, RejectIllegalMove, SelectPromotion, etc.)

import chessy/board.{type Board, type Position, Position}
import chessy/fen
import chessy/moves
import chessy/types.{
  type CastlingRights, type Color, type DrawReason, type GameOutcome, type Move,
  type Piece, type PieceKind, type Square, A, Bishop, Black, CastlingRights,
  Checkmate, D, Draw, F, FiftyMoveRule, H, InProgress, InsufficientMaterial,
  King, Knight, Pawn, Piece, Square, Stalemate, ThreefoldRepetition, White,
}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

// ---- Types ----

/// A record of a single move in the game history.
pub type HistoryEntry {
  HistoryEntry(
    move: Move,
    piece_moved: Piece,
    piece_captured: Option(Piece),
    promotion_piece: Option(PieceKind),
    position_before: Position,
    is_en_passant: Bool,
    is_castling: Bool,
  )
}

/// An immutable snapshot of a chess game.
/// Every operation (apply_move, select_promotion, etc.) returns a new Game.
pub type Game {
  Game(position: Position, history: List(HistoryEntry))
}

/// Errors returned when a move is rejected.
pub type MoveError {
  IllegalMove
  GameAlreadyOver
}

/// Errors returned when promotion selection fails.
pub type PromotionError {
  NoPromotionPending
  InvalidPromotionPiece
}

// ---- Game creation (rules NewStandardGame, NewGameFromPosition) ----

/// Creates a new game from the standard starting position.
pub fn new() -> Game {
  Game(position: board.initial_position(), history: [])
}

/// Creates a new game from a FEN string.
/// Returns Error with the FEN parse error if the string is invalid.
pub fn from_fen(fen_string: String) -> Result(Game, fen.FenError) {
  case fen.parse(fen_string) {
    Ok(position) -> Ok(Game(position:, history: []))
    Error(err) -> Error(err)
  }
}

// ---- Game state queries (GameStateView surface) ----

/// Returns the outcome of the game.
pub fn outcome(game: Game) -> GameOutcome {
  derive_outcome(game)
}

/// Returns True if the game ended in checkmate.
pub fn is_checkmate(game: Game) -> Bool {
  case outcome(game) {
    Checkmate(_) -> True
    _ -> False
  }
}

/// Returns True if the game ended in a draw.
pub fn is_draw(game: Game) -> Bool {
  case outcome(game) {
    Draw(_) -> True
    _ -> False
  }
}

/// Returns the draw reason, or None if the game is not drawn.
pub fn draw_reason(game: Game) -> Option(DrawReason) {
  case outcome(game) {
    Draw(reason) -> Some(reason)
    _ -> None
  }
}

/// Returns True if the active side's king is in check.
pub fn is_in_check(game: Game) -> Bool {
  moves.is_king_in_check(game.position.board, game.position.active_color)
}

/// Returns all legal moves for the active color.
pub fn legal_moves(game: Game) -> List(Move) {
  moves.legal_moves(game.position)
}

/// Returns the color whose turn it is.
pub fn active_color(game: Game) -> Color {
  game.position.active_color
}

/// Returns True if a pawn promotion is pending (a pawn sits on the back rank
/// awaiting promotion resolution).
pub fn has_pending_promotion(game: Game) -> Bool {
  pending_promotion_square(game.position) != None
}

/// Returns pieces captured by the given color.
pub fn captured_by(game: Game, color: Color) -> List(Piece) {
  list.filter_map(game.history, fn(entry) {
    case entry.piece_captured {
      Some(piece) if piece.color != color -> Ok(piece)
      _ -> Error(Nil)
    }
  })
}

// ---- Move application (rules ApplyMove, RejectIllegalMove) ----

/// Applies a move to the game, returning a new Game.
/// Returns Error(IllegalMove) if the move is not legal.
/// Returns Error(GameAlreadyOver) if the game outcome is not InProgress.
pub fn apply_move(game: Game, move: Move) -> Result(Game, MoveError) {
  case outcome(game) {
    InProgress -> {
      let legal = moves.legal_moves(game.position)
      case list.contains(legal, move) {
        False -> Error(IllegalMove)
        True -> Ok(do_apply_move(game, move))
      }
    }
    _ -> Error(GameAlreadyOver)
  }
}

// ---- Pawn promotion (rule SelectPromotion) ----

/// Resolves a pending pawn promotion by replacing the pawn with the given piece kind.
/// Valid promotion pieces: Queen, Rook, Bishop, Knight.
pub fn select_promotion(
  game: Game,
  piece_kind: PieceKind,
) -> Result(Game, PromotionError) {
  case pending_promotion_square(game.position) {
    None -> Error(NoPromotionPending)
    Some(square) -> {
      case piece_kind {
        King | Pawn -> Error(InvalidPromotionPiece)
        _ -> {
          // The pawn is on the back rank - replace it with the chosen piece.
          // Figure out whose pawn it is from the piece on the square.
          let pawn_color = case board.piece_at(game.position.board, square) {
            Some(Piece(Pawn, c)) -> c
            _ -> game.position.active_color
          }
          let promoted_piece = Piece(piece_kind, pawn_color)
          let new_board =
            board.set_piece(game.position.board, square, promoted_piece)
          let new_position = Position(..game.position, board: new_board)
          // Update the last history entry with the promotion piece
          let new_history = case game.history {
            [last, ..rest] -> [
              HistoryEntry(..last, promotion_piece: Some(piece_kind)),
              ..rest
            ]
            [] -> []
          }
          Ok(Game(position: new_position, history: new_history))
        }
      }
    }
  }
}

// ---- History navigation (rules NavigateToHistoryEntry, NavigateToStart) ----

/// Navigates to the position before the move at the given zero-based index.
/// Returns Error(Nil) if the index is out of bounds.
pub fn navigate_to(game: Game, move_index: Int) -> Result(Game, Nil) {
  case move_index >= 0 && move_index < list.length(game.history) {
    False -> Error(Nil)
    True -> {
      case move_index {
        0 -> {
          // Navigate to start
          case game.history {
            [] -> Error(Nil)
            _ -> {
              let assert Ok(first) = list.first(game.history)
              Ok(Game(position: first.position_before, history: []))
            }
          }
        }
        _ -> {
          // Navigate to entry at move_index
          let target = list_at(game.history, move_index)
          case target {
            Error(Nil) -> Error(Nil)
            Ok(entry) -> {
              let trimmed = list.take(game.history, move_index)
              Ok(Game(position: entry.position_before, history: trimmed))
            }
          }
        }
      }
    }
  }
}

// ---- Internal: apply move mechanics ----

fn do_apply_move(game: Game, move: Move) -> Game {
  let pos = game.position
  let b = pos.board
  let color = pos.active_color

  let assert Some(moved_piece) = board.piece_at(b, move.from)
  let captured_piece = determine_captured_piece(b, move, moved_piece, color)
  let is_ep = is_en_passant_capture(b, move, moved_piece)
  let is_castle = is_castling_move(moved_piece, move)

  // Build the new board
  let new_board = apply_move_to_board(b, move, moved_piece, color)

  // Handle pawn promotion: check if pawn reached back rank
  let promotion_rank = case color {
    White -> 8
    Black -> 1
  }
  let is_promotion = moved_piece.kind == Pawn && move.to.rank == promotion_rank

  // Update castling rights
  let new_castling =
    update_castling_rights(pos.castling_rights, move, moved_piece)

  // Update en passant target
  let new_ep = case moved_piece.kind {
    Pawn -> {
      let rank_diff = move.to.rank - move.from.rank
      case rank_diff == 2 || rank_diff == -2 {
        True -> {
          let ep_rank = { move.from.rank + move.to.rank } / 2
          Some(Square(move.from.file, ep_rank))
        }
        False -> None
      }
    }
    _ -> None
  }

  // Update halfmove clock (reset on pawn move or capture)
  let new_halfmove = case
    moved_piece.kind == Pawn || option.is_some(captured_piece)
  {
    True -> 0
    False -> pos.halfmove_clock + 1
  }

  // Update fullmove number (increment after Black's move)
  let new_fullmove = case color {
    Black -> pos.fullmove_number + 1
    White -> pos.fullmove_number
  }

  let new_position =
    Position(
      board: new_board,
      active_color: types.opposite_color(color),
      castling_rights: new_castling,
      en_passant_target: new_ep,
      halfmove_clock: new_halfmove,
      fullmove_number: new_fullmove,
    )

  let entry =
    HistoryEntry(
      move:,
      piece_moved: moved_piece,
      piece_captured: captured_piece,
      promotion_piece: case is_promotion {
        True -> None
        // Will be filled in by select_promotion
        False -> None
      },
      position_before: pos,
      is_en_passant: is_ep,
      is_castling: is_castle,
    )

  Game(position: new_position, history: list.append(game.history, [entry]))
}

fn apply_move_to_board(
  b: Board,
  move: Move,
  piece: Piece,
  color: Color,
) -> Board {
  let b1 = board.move_piece(b, move.from, move.to)

  case piece.kind {
    // En passant: remove captured pawn
    Pawn -> {
      let is_ep =
        types.file_to_index(move.from.file) != types.file_to_index(move.to.file)
        && board.is_empty(b, move.to)
      case is_ep {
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
    King -> {
      let file_diff =
        types.file_to_index(move.to.file) - types.file_to_index(move.from.file)
      case file_diff {
        2 -> {
          // Kingside
          let rook_from = Square(H, move.from.rank)
          let rook_to = Square(F, move.from.rank)
          board.move_piece(b1, rook_from, rook_to)
        }
        -2 -> {
          // Queenside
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

fn determine_captured_piece(
  b: Board,
  move: Move,
  moved_piece: Piece,
  color: Color,
) -> Option(Piece) {
  // Normal capture
  case board.piece_at(b, move.to) {
    Some(piece) -> Some(piece)
    None -> {
      // En passant capture
      case is_en_passant_capture(b, move, moved_piece) {
        True -> {
          let captured_rank = case color {
            White -> move.to.rank - 1
            Black -> move.to.rank + 1
          }
          board.piece_at(b, Square(move.to.file, captured_rank))
        }
        False -> None
      }
    }
  }
}

fn is_en_passant_capture(b: Board, move: Move, piece: Piece) -> Bool {
  piece.kind == Pawn
  && types.file_to_index(move.from.file) != types.file_to_index(move.to.file)
  && board.is_empty(b, move.to)
}

fn is_castling_move(piece: Piece, move: Move) -> Bool {
  let file_diff =
    types.file_to_index(move.to.file) - types.file_to_index(move.from.file)
  piece.kind == King && { file_diff == 2 || file_diff == -2 }
}

fn update_castling_rights(
  rights: CastlingRights,
  the_move: Move,
  piece: Piece,
) -> CastlingRights {
  // King moves remove both castling rights for that side
  let rights1 = case piece.kind {
    King ->
      case piece.color {
        White ->
          CastlingRights(
            ..rights,
            white_kingside: False,
            white_queenside: False,
          )
        Black ->
          CastlingRights(
            ..rights,
            black_kingside: False,
            black_queenside: False,
          )
      }
    _ -> rights
  }

  // Rook moves from starting square remove that side's castling
  let from = the_move.from
  let rights2 = update_castling_for_square(rights1, from, True)

  // Rook captured on starting square also removes castling
  let to = the_move.to
  update_castling_for_square(rights2, to, False)
}

fn update_castling_for_square(
  rights: CastlingRights,
  square: Square,
  _is_from: Bool,
) -> CastlingRights {
  let file = square.file
  let rank = square.rank
  case file, rank {
    A, 1 -> CastlingRights(..rights, white_queenside: False)
    H, 1 -> CastlingRights(..rights, white_kingside: False)
    A, 8 -> CastlingRights(..rights, black_queenside: False)
    H, 8 -> CastlingRights(..rights, black_kingside: False)
    _, _ -> rights
  }
}

// ---- Internal: outcome detection ----

fn derive_outcome(game: Game) -> GameOutcome {
  let pos = game.position
  let legal = moves.legal_moves(pos)
  let in_check = moves.is_king_in_check(pos.board, pos.active_color)

  case list.length(legal) {
    0 ->
      case in_check {
        True -> Checkmate(types.opposite_color(pos.active_color))
        False -> Draw(Stalemate)
      }
    _ -> {
      // Check for draw conditions
      case draw_condition(game) {
        Some(reason) -> Draw(reason)
        None -> InProgress
      }
    }
  }
}

fn draw_condition(game: Game) -> Option(DrawReason) {
  let pos = game.position

  // Fifty-move rule
  case pos.halfmove_clock >= 100 {
    True -> Some(FiftyMoveRule)
    False -> {
      // Threefold repetition
      case is_threefold_repetition(game) {
        True -> Some(ThreefoldRepetition)
        False -> {
          // Insufficient material
          case is_insufficient_material(pos.board) {
            True -> Some(InsufficientMaterial)
            False -> None
          }
        }
      }
    }
  }
}

// ---- Internal: draw detection helpers ----

/// Checks for threefold repetition by comparing position FEN strings
/// (board + active color + castling + en passant, excluding move counters).
fn is_threefold_repetition(game: Game) -> Bool {
  let current_key = position_key(game.position)
  let history_keys =
    list.map(game.history, fn(entry) { position_key(entry.position_before) })
  let all_keys = [current_key, ..history_keys]
  count_occurrences(all_keys, current_key) >= 3
}

/// A position key for repetition detection: board layout + active color +
/// castling rights + en passant target. Move counters are excluded.
fn position_key(pos: Position) -> String {
  let board_fen = position_board_fen(pos)
  let color_str = case pos.active_color {
    White -> "w"
    Black -> "b"
  }
  let ep_str = case pos.en_passant_target {
    None -> "-"
    Some(sq) -> fen.square_to_string(sq)
  }
  board_fen
  <> " "
  <> color_str
  <> " "
  <> castling_key(pos.castling_rights)
  <> " "
  <> ep_str
}

fn position_board_fen(pos: Position) -> String {
  // Use fen.to_string and extract the board part
  let full = fen.to_string(pos)
  case string.split_once(full, " ") {
    Ok(#(board_part, _)) -> board_part
    Error(Nil) -> full
  }
}

fn castling_key(rights: CastlingRights) -> String {
  let s =
    ""
    |> fn(s) {
      case rights.white_kingside {
        True -> s <> "K"
        False -> s
      }
    }
    |> fn(s) {
      case rights.white_queenside {
        True -> s <> "Q"
        False -> s
      }
    }
    |> fn(s) {
      case rights.black_kingside {
        True -> s <> "k"
        False -> s
      }
    }
    |> fn(s) {
      case rights.black_queenside {
        True -> s <> "q"
        False -> s
      }
    }
  case s {
    "" -> "-"
    _ -> s
  }
}

fn count_occurrences(items: List(String), target: String) -> Int {
  list.fold(items, 0, fn(acc, item) {
    case item == target {
      True -> acc + 1
      False -> acc
    }
  })
}

/// Checks for insufficient material.
/// Insufficient material occurs when no sequence of legal moves can lead to checkmate:
/// - King vs King
/// - King + Bishop vs King
/// - King + Knight vs King
/// - King + Bishop vs King + Bishop (same color bishops)
pub fn is_insufficient_material(b: Board) -> Bool {
  let all = board.all_pieces(b)
  let piece_count = list.length(all)

  case piece_count {
    // K vs K
    2 -> True
    // K+minor vs K
    3 -> {
      let non_kings =
        list.filter(all, fn(entry) {
          let #(_, piece) = entry
          piece.kind != King
        })
      case non_kings {
        [#(_, piece)] -> piece.kind == Bishop || piece.kind == Knight
        _ -> False
      }
    }
    // K+B vs K+B with same-color bishops
    4 -> {
      let bishops =
        list.filter(all, fn(entry) {
          let #(_, piece) = entry
          piece.kind == Bishop
        })
      case bishops {
        [#(sq1, p1), #(sq2, p2)] ->
          p1.color != p2.color && square_color(sq1) == square_color(sq2)
        _ -> False
      }
    }
    _ -> False
  }
}

/// Returns the color of a square (light or dark) for bishop same-color check.
fn square_color(square: Square) -> Int {
  { types.file_to_index(square.file) + square.rank } % 2
}

/// Finds a pawn sitting on the promotion rank awaiting promotion.
fn pending_promotion_square(pos: Position) -> Option(Square) {
  let all = board.all_pieces(pos.board)
  list.find_map(all, fn(entry) {
    let #(square, piece) = entry
    case piece.kind {
      Pawn -> {
        let promo_rank = case piece.color {
          White -> 8
          Black -> 1
        }
        case square.rank == promo_rank {
          True -> Ok(square)
          False -> Error(Nil)
        }
      }
      _ -> Error(Nil)
    }
  })
  |> option.from_result
}

// ---- Utility ----

fn list_at(items: List(a), index: Int) -> Result(a, Nil) {
  case items, index {
    [], _ -> Error(Nil)
    [first, ..], 0 -> Ok(first)
    [_, ..rest], n -> list_at(rest, n - 1)
  }
}
