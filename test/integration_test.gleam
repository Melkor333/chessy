// Integration tests: end-to-end scenarios exercising the full API.

import chessy/board
import chessy/fen
import chessy/game.{type Game}
import chessy/pgn
import chessy/types.{
  B, Black, C, Checkmate, D, E, F, FiftyMoveRule, G, H, InProgress, King, Move,
  Pawn, Piece, Queen, Rook, Square, Stalemate, White,
}
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleeunit

pub fn main() {
  gleeunit.main()
}

fn play(g: Game, from: types.Square, to: types.Square) -> Game {
  let assert Ok(next) = game.apply_move(g, Move(from, to))
  next
}

// ---- Full game: Scholar's Mate ----

pub fn full_scholars_mate_test() {
  let g = game.new()

  // 1. e4 e5
  let g = play(g, Square(E, 2), Square(E, 4))
  let assert Black = game.active_color(g)
  let g = play(g, Square(E, 7), Square(E, 5))

  // 2. Bc4 Nc6
  let g = play(g, Square(F, 1), Square(C, 4))
  let g = play(g, Square(B, 8), Square(C, 6))

  // 3. Qh5 Nf6??
  let g = play(g, Square(D, 1), Square(H, 5))
  let g = play(g, Square(G, 8), Square(F, 6))

  // 4. Qxf7#
  let g = play(g, Square(H, 5), Square(F, 7))

  // Verify checkmate
  let assert True = game.is_checkmate(g)
  let assert Checkmate(White) = game.outcome(g)
  let assert True = game.is_in_check(g)
  let assert 0 = list.length(game.legal_moves(g))
  let assert 7 = list.length(g.history)

  // Verify PGN
  let pgn_str = pgn.to_string(g)
  let assert True = string.ends_with(pgn_str, "1-0")

  // Verify captures
  let white_captures = game.captured_by(g, White)
  let assert 1 = list.length(white_captures)
  let assert [Piece(Pawn, Black)] = white_captures

  // Verify immutability: original game is unchanged
  let original = game.new()
  let assert InProgress = game.outcome(original)
  let assert White = game.active_color(original)
}

// ---- Full game: Fool's Mate ----

pub fn full_fools_mate_test() {
  let g = game.new()
  // 1. f3 e5 2. g4 Qh4#
  let g = play(g, Square(F, 2), Square(F, 3))
  let g = play(g, Square(E, 7), Square(E, 5))
  let g = play(g, Square(G, 2), Square(G, 4))
  let g = play(g, Square(D, 8), Square(H, 4))

  let assert True = game.is_checkmate(g)
  let assert Checkmate(Black) = game.outcome(g)
  let pgn_str = pgn.to_string(g)
  let assert True = string.ends_with(pgn_str, "0-1")
}

// ---- FEN round-trip through game ----

pub fn fen_roundtrip_test() {
  let original_fen = fen.starting_fen
  let assert Ok(g) = game.from_fen(original_fen)
  let assert "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" =
    fen.to_string(g.position)
}

// ---- Castling integration ----

pub fn kingside_castling_integration_test() {
  // Play a real game reaching kingside castling
  let g = game.new()
  // 1. e4 e5 2. Nf3 Nc6 3. Bc4 Bc5 4. O-O
  let g = play(g, Square(E, 2), Square(E, 4))
  let g = play(g, Square(E, 7), Square(E, 5))
  let g = play(g, Square(G, 1), Square(F, 3))
  let g = play(g, Square(B, 8), Square(C, 6))
  let g = play(g, Square(F, 1), Square(C, 4))
  let g = play(g, Square(F, 8), Square(C, 5))
  // Castle kingside
  let g = play(g, Square(E, 1), Square(G, 1))

  // Verify king and rook positions
  let assert Some(Piece(King, White)) =
    board.piece_at(g.position.board, Square(G, 1))
  let assert Some(Piece(Rook, White)) =
    board.piece_at(g.position.board, Square(F, 1))
  let assert None = board.piece_at(g.position.board, Square(E, 1))
  let assert None = board.piece_at(g.position.board, Square(H, 1))

  // Verify castling rights removed
  let assert False = g.position.castling_rights.white_kingside
  let assert False = g.position.castling_rights.white_queenside

  // Verify PGN includes O-O
  let pgn_str = pgn.to_string(g)
  let assert True = string.contains(pgn_str, "O-O")
}

// ---- En passant integration ----

pub fn en_passant_integration_test() {
  let g = game.new()
  // 1. e4 d5 2. e5 f5 3. exf6 (en passant)
  let g = play(g, Square(E, 2), Square(E, 4))
  let g = play(g, Square(D, 7), Square(D, 5))
  let g = play(g, Square(E, 4), Square(E, 5))
  let g = play(g, Square(F, 7), Square(F, 5))
  // En passant target should be f6
  let assert Some(Square(F, 6)) = g.position.en_passant_target
  let g = play(g, Square(E, 5), Square(F, 6))

  // f5 pawn captured, white pawn on f6
  let assert None = board.piece_at(g.position.board, Square(F, 5))
  let assert Some(Piece(Pawn, White)) =
    board.piece_at(g.position.board, Square(F, 6))

  // History should record en passant
  let assert Ok(last_entry) = list.last(g.history)
  let assert True = last_entry.is_en_passant
}

// ---- Promotion integration ----

pub fn promotion_integration_test() {
  let assert Ok(g) = game.from_fen("2k5/4P3/8/8/8/8/8/4K3 w - - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 7), Square(E, 8)))
  let assert True = game.has_pending_promotion(g1)
  let assert Ok(g2) = game.select_promotion(g1, Queen)
  let assert False = game.has_pending_promotion(g2)
  let assert Some(Piece(Queen, White)) =
    board.piece_at(g2.position.board, Square(E, 8))

  // PGN should show promotion
  let pgn_str = pgn.to_string(g2)
  let assert True = string.contains(pgn_str, "e8=Q")
}

// ---- History navigation integration ----

pub fn history_navigation_integration_test() {
  let g = game.new()
  let g = play(g, Square(E, 2), Square(E, 4))
  let g = play(g, Square(E, 7), Square(E, 5))
  let g = play(g, Square(G, 1), Square(F, 3))

  let assert 3 = list.length(g.history)

  // Navigate to start
  let assert Ok(g_start) = game.navigate_to(g, 0)
  let assert 0 = list.length(g_start.history)
  let assert White = game.active_color(g_start)
  // Should be the starting position
  let assert "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" =
    fen.to_string(g_start.position)

  // Navigate to after move 1
  let assert Ok(g1) = game.navigate_to(g, 1)
  let assert 1 = list.length(g1.history)
  let assert Black = game.active_color(g1)

  // Original game is unchanged
  let assert 3 = list.length(g.history)
}

// ---- Draw: stalemate integration ----

pub fn stalemate_integration_test() {
  let assert Ok(g) = game.from_fen("k7/8/KQ6/8/8/8/8/8 b - - 0 1")
  let assert True = game.is_draw(g)
  let assert Some(Stalemate) = game.draw_reason(g)
  let assert False = game.is_in_check(g)
  let assert 0 = list.length(game.legal_moves(g))
  let pgn_str = pgn.to_string(g)
  let assert "1/2-1/2" = pgn_str
}

// ---- Draw: insufficient material ----

pub fn king_vs_king_draw_test() {
  // K vs K should be insufficient material
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K3 w - - 0 1")
  let assert True = game.is_insufficient_material(g.position.board)
}

pub fn king_bishop_vs_king_draw_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4KB2 w - - 0 1")
  let assert True = game.is_insufficient_material(g.position.board)
}

// ---- Move rejection integration ----

pub fn reject_illegal_move_test() {
  let g = game.new()
  // Can't move a pawn 3 squares
  let assert Error(game.IllegalMove) =
    game.apply_move(g, Move(Square(E, 2), Square(E, 5)))
  // Can't move opponent's piece
  let assert Error(game.IllegalMove) =
    game.apply_move(g, Move(Square(E, 7), Square(E, 5)))
  // Can't move from empty square
  let assert Error(game.IllegalMove) =
    game.apply_move(g, Move(Square(E, 4), Square(E, 5)))
}

pub fn reject_move_after_checkmate_test() {
  let assert Ok(g) = game.from_fen("6k1/8/8/8/8/8/5PPP/r5K1 w - - 0 1")
  let assert True = game.is_checkmate(g)
  let assert Error(game.GameAlreadyOver) =
    game.apply_move(g, Move(Square(F, 2), Square(F, 3)))
}

// ---- Legal moves in starting position ----

pub fn starting_position_legal_moves_test() {
  let g = game.new()
  let legal = game.legal_moves(g)
  let assert 20 = list.length(legal)
}

// ---- Perft-style: move count after 1. e4 ----

pub fn after_e4_black_has_20_moves_test() {
  let g = game.new()
  let g = play(g, Square(E, 2), Square(E, 4))
  let legal = game.legal_moves(g)
  let assert 20 = list.length(legal)
}

// ---- Fifty-move rule integration ----

pub fn fifty_move_rule_draw_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K3 w - - 100 50")
  let assert True = game.is_draw(g)
  let assert Some(FiftyMoveRule) = game.draw_reason(g)
}
