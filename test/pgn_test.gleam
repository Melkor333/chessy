import chessy/game.{type Game}
import chessy/pgn
import chessy/types.{B, C, D, E, F, G, H, Move, Queen, Square}
import gleam/list
import gleam/string
import gleeunit

pub fn main() {
  gleeunit.main()
}

// Helper: apply a sequence of moves
fn play_moves(g: Game, move_list: List(#(types.Square, types.Square))) -> Game {
  list.fold(move_list, g, fn(g, m) {
    let #(from, to) = m
    let assert Ok(next) = game.apply_move(g, Move(from, to))
    next
  })
}

// ---- PGN export ----

pub fn pgn_empty_game_test() {
  let g = game.new()
  let assert "*" = pgn.to_string(g)
}

pub fn pgn_single_move_test() {
  let g = game.new()
  let g = play_moves(g, [#(Square(E, 2), Square(E, 4))])
  let result = pgn.to_string(g)
  let assert "1. e4 *" = result
}

pub fn pgn_two_moves_test() {
  let g = game.new()
  let g =
    play_moves(g, [
      #(Square(E, 2), Square(E, 4)),
      #(Square(E, 7), Square(E, 5)),
    ])
  let assert "1. e4 e5 *" = pgn.to_string(g)
}

pub fn pgn_knight_move_test() {
  let g = game.new()
  let g =
    play_moves(g, [
      #(Square(G, 1), Square(F, 3)),
    ])
  let assert "1. Nf3 *" = pgn.to_string(g)
}

pub fn pgn_capture_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1")
  let g = play_moves(g, [#(Square(E, 4), Square(D, 5))])
  let result = pgn.to_string(g)
  // Pawn capture: exd5
  let assert "1. exd5 *" = result
}

pub fn pgn_scholars_mate_test() {
  // 1. e4 e5 2. Bc4 Nc6 3. Qh5 Nf6 4. Qxf7#
  let g = game.new()
  let g =
    play_moves(g, [
      #(Square(E, 2), Square(E, 4)),
      #(Square(E, 7), Square(E, 5)),
      #(Square(F, 1), Square(C, 4)),
      #(Square(B, 8), Square(C, 6)),
      #(Square(D, 1), Square(H, 5)),
      #(Square(G, 8), Square(F, 6)),
      #(Square(H, 5), Square(F, 7)),
    ])
  let result = pgn.to_string(g)
  // Should end with 1-0
  let assert True = ends_with(result, "1-0")
  // Should contain Qxf7 (with # for mate) 
  let assert True = contains(result, "Qxf7")
}

pub fn pgn_castling_kingside_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K2R w K - 0 1")
  let g = play_moves(g, [#(Square(E, 1), Square(G, 1))])
  let result = pgn.to_string(g)
  let assert "1. O-O *" = result
}

pub fn pgn_castling_queenside_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/R3K3 w Q - 0 1")
  let g = play_moves(g, [#(Square(E, 1), Square(C, 1))])
  let result = pgn.to_string(g)
  let assert "1. O-O-O *" = result
}

pub fn pgn_promotion_test() {
  let assert Ok(g) = game.from_fen("2k5/4P3/8/8/8/8/8/4K3 w - - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 7), Square(E, 8)))
  let assert Ok(g2) = game.select_promotion(g1, Queen)
  let result = pgn.to_string(g2)
  let assert "1. e8=Q *" = result
}

pub fn pgn_stalemate_result_test() {
  let assert Ok(g) = game.from_fen("k7/8/KQ6/8/8/8/8/8 b - - 0 1")
  let result = pgn.to_string(g)
  let assert "1/2-1/2" = result
}

pub fn pgn_multiple_moves_test() {
  // Italian game opening
  let g = game.new()
  let g =
    play_moves(g, [
      #(Square(E, 2), Square(E, 4)),
      #(Square(E, 7), Square(E, 5)),
      #(Square(G, 1), Square(F, 3)),
      #(Square(B, 8), Square(C, 6)),
      #(Square(F, 1), Square(C, 4)),
    ])
  let result = pgn.to_string(g)
  let assert "1. e4 e5 2. Nf3 Nc6 3. Bc4 *" = result
}

// Helpers
fn ends_with(s: String, suffix: String) -> Bool {
  string.ends_with(s, suffix)
}

fn contains(s: String, needle: String) -> Bool {
  string.contains(s, needle)
}
