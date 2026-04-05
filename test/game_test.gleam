import chessy/board
import chessy/game.{type Game}
import chessy/types.{
  A, B, Black, C, Checkmate, D, Draw, E, F, FiftyMoveRule, G, H, InProgress,
  King, Knight, Move, Pawn, Piece, Queen, Rook, Square, Stalemate, White,
}
import gleam/list
import gleam/option.{None, Some}
import gleeunit

pub fn main() {
  gleeunit.main()
}

// Helper: apply a sequence of moves (from, to) pairs
fn play_moves(g: Game, move_list: List(#(types.Square, types.Square))) -> Game {
  list.fold(move_list, g, fn(g, m) {
    let #(from, to) = m
    let assert Ok(next) = game.apply_move(g, Move(from, to))
    next
  })
}

// ---- Game creation ----

pub fn new_game_test() {
  let g = game.new()
  let assert InProgress = game.outcome(g)
  let assert False = game.is_checkmate(g)
  let assert False = game.is_draw(g)
  let assert None = game.draw_reason(g)
  let assert False = game.is_in_check(g)
  let assert White = game.active_color(g)
  let assert 20 = list.length(game.legal_moves(g))
  let assert [] = g.history
}

pub fn from_fen_valid_test() {
  let assert Ok(g) =
    game.from_fen("rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1")
  let assert Black = game.active_color(g)
}

pub fn from_fen_invalid_test() {
  let assert Error(_) = game.from_fen("invalid fen string")
}

// ---- Apply move ----

pub fn apply_move_e2_e4_test() {
  let g = game.new()
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 2), Square(E, 4)))
  let assert Black = game.active_color(g1)
  let assert InProgress = game.outcome(g1)
  let assert 1 = list.length(g1.history)
}

pub fn apply_move_preserves_original_test() {
  // Immutability guarantee from the spec
  let g = game.new()
  let assert Ok(_g1) = game.apply_move(g, Move(Square(E, 2), Square(E, 4)))
  // Original game is unchanged
  let assert White = game.active_color(g)
  let assert 0 = list.length(g.history)
}

pub fn apply_illegal_move_test() {
  let g = game.new()
  // e2-e5 is not a legal move
  let assert Error(game.IllegalMove) =
    game.apply_move(g, Move(Square(E, 2), Square(E, 5)))
}

pub fn apply_move_after_game_over_test() {
  // Scholar's mate
  let assert Ok(g) =
    game.from_fen(
      "rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq - 0 2",
    )
  let assert Ok(g1) = game.apply_move(g, Move(Square(D, 8), Square(H, 4)))
  let assert True = game.is_checkmate(g1)
  // Can't make moves after checkmate
  let assert Error(game.GameAlreadyOver) =
    game.apply_move(g1, Move(Square(E, 2), Square(E, 4)))
}

// ---- History entry ----

pub fn history_entry_records_piece_test() {
  let g = game.new()
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 2), Square(E, 4)))
  let assert [entry] = g1.history
  let assert Piece(Pawn, White) = entry.piece_moved
  let assert None = entry.piece_captured
  let assert False = entry.is_en_passant
  let assert False = entry.is_castling
}

pub fn history_entry_capture_test() {
  // Set up a capture scenario
  let assert Ok(g) = game.from_fen("4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 4), Square(D, 5)))
  let assert [entry] = g1.history
  let assert Some(Piece(Pawn, Black)) = entry.piece_captured
}

pub fn history_entry_en_passant_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 5), Square(D, 6)))
  let assert [entry] = g1.history
  let assert True = entry.is_en_passant
  let assert Some(Piece(Pawn, Black)) = entry.piece_captured
}

pub fn history_entry_castling_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K2R w K - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 1), Square(G, 1)))
  let assert [entry] = g1.history
  let assert True = entry.is_castling
  let assert Piece(King, White) = entry.piece_moved
  // Verify the rook also moved
  let assert Some(Piece(Rook, White)) =
    board.piece_at(g1.position.board, Square(F, 1))
  let assert None = board.piece_at(g1.position.board, Square(H, 1))
}

// ---- Castling rights updates ----

pub fn castling_rights_after_king_move_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/R3K2R w KQ - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 1), Square(E, 2)))
  let assert False = g1.position.castling_rights.white_kingside
  let assert False = g1.position.castling_rights.white_queenside
}

pub fn castling_rights_after_rook_move_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/R3K2R w KQ - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(H, 1), Square(H, 2)))
  let assert False = g1.position.castling_rights.white_kingside
  let assert True = g1.position.castling_rights.white_queenside
}

// ---- En passant target ----

pub fn en_passant_target_set_after_double_push_test() {
  let g = game.new()
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 2), Square(E, 4)))
  let assert Some(Square(E, 3)) = g1.position.en_passant_target
}

pub fn en_passant_target_cleared_after_other_move_test() {
  let g = game.new()
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 2), Square(E, 4)))
  let assert Ok(g2) = game.apply_move(g1, Move(Square(D, 7), Square(D, 6)))
  let assert None = g2.position.en_passant_target
}

// ---- Halfmove clock ----

pub fn halfmove_clock_reset_on_pawn_move_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/4P3/4K3 w - - 5 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 2), Square(E, 4)))
  let assert 0 = g1.position.halfmove_clock
}

pub fn halfmove_clock_increments_on_non_pawn_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K2R w K - 5 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(H, 1), Square(H, 2)))
  let assert 6 = g1.position.halfmove_clock
}

// ---- Fullmove number ----

pub fn fullmove_number_increments_after_black_test() {
  let g = game.new()
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 2), Square(E, 4)))
  let assert 1 = g1.position.fullmove_number
  let assert Ok(g2) = game.apply_move(g1, Move(Square(E, 7), Square(E, 5)))
  let assert 2 = g2.position.fullmove_number
}

// ---- Checkmate ----

pub fn scholars_mate_test() {
  // 1. e4 e5 2. Bc4 Nc6 3. Qh5 Nf6?? 4. Qxf7#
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
  let assert True = game.is_checkmate(g)
  let assert Checkmate(White) = game.outcome(g)
  let assert True = game.is_in_check(g)
  let assert 0 = list.length(game.legal_moves(g))
}

pub fn back_rank_mate_test() {
  // Black rook delivers back-rank mate: white king on g1 hemmed in by pawns
  let assert Ok(_g) = game.from_fen("r5k1/8/8/8/8/8/5PPP/6K1 w - - 0 1")
  // Rook on a8 doesn't attack g1... need a proper back rank mate
  // White king on g1, pawns f2,g2,h2, black rook on a1
  let assert Ok(g2) = game.from_fen("6k1/8/8/8/8/8/5PPP/r5K1 w - - 0 1")
  let assert True = game.is_checkmate(g2)
  let assert Checkmate(Black) = game.outcome(g2)
}

// ---- Stalemate ----

pub fn stalemate_test() {
  // Classic stalemate: black king in corner, white king and queen control all squares
  // Black king on a8, white king on a6, white queen on b6
  // a8: not attacked directly. a7: attacked by Ka6 and Qb6. b8: attacked by Qb6. b7: attacked by Ka6 and Qb6.
  let assert Ok(g) = game.from_fen("k7/8/KQ6/8/8/8/8/8 b - - 0 1")
  let assert True = game.is_draw(g)
  let assert Some(Stalemate) = game.draw_reason(g)
  let assert Draw(Stalemate) = game.outcome(g)
}

// ---- Fifty-move rule ----

pub fn fifty_move_rule_test() {
  // halfmove_clock at 100 = 50 full moves without pawn move or capture
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K3 w - - 100 50")
  let assert True = game.is_draw(g)
  let assert Some(FiftyMoveRule) = game.draw_reason(g)
}

pub fn not_fifty_move_rule_at_99_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K2R w - - 99 50")
  let assert InProgress = game.outcome(g)
}

// ---- Insufficient material ----

pub fn insufficient_material_k_vs_k_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K3 w - - 0 1")
  // K vs K - but this would also be stalemate or have no legal moves depending on position
  // With just two kings and halfmove < 100, check insufficient material
  let assert True = game.is_insufficient_material(g.position.board)
}

pub fn insufficient_material_k_b_vs_k_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4KB2 w - - 0 1")
  let assert True = game.is_insufficient_material(g.position.board)
}

pub fn insufficient_material_k_n_vs_k_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4KN2 w - - 0 1")
  let assert True = game.is_insufficient_material(g.position.board)
}

pub fn sufficient_material_k_r_vs_k_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/8/4K2R w - - 0 1")
  let assert False = game.is_insufficient_material(g.position.board)
}

pub fn sufficient_material_k_p_vs_k_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/8/8/8/4P3/4K3 w - - 0 1")
  let assert False = game.is_insufficient_material(g.position.board)
}

// ---- Pawn promotion ----

pub fn pawn_promotion_pending_test() {
  // White pawn about to promote (black king out of the way)
  let assert Ok(g) = game.from_fen("2k5/4P3/8/8/8/8/8/4K3 w - - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 7), Square(E, 8)))
  // Now there's a pawn on e8 awaiting promotion
  let assert True = game.has_pending_promotion(g1)
}

pub fn pawn_promotion_select_queen_test() {
  let assert Ok(g) = game.from_fen("2k5/4P3/8/8/8/8/8/4K3 w - - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 7), Square(E, 8)))
  let assert Ok(g2) = game.select_promotion(g1, Queen)
  let assert False = game.has_pending_promotion(g2)
  let assert Some(Piece(Queen, White)) =
    board.piece_at(g2.position.board, Square(E, 8))
}

pub fn pawn_promotion_select_knight_test() {
  let assert Ok(g) = game.from_fen("2k5/4P3/8/8/8/8/8/4K3 w - - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 7), Square(E, 8)))
  let assert Ok(g2) = game.select_promotion(g1, Knight)
  let assert Some(Piece(Knight, White)) =
    board.piece_at(g2.position.board, Square(E, 8))
}

pub fn pawn_promotion_invalid_king_test() {
  let assert Ok(g) = game.from_fen("2k5/4P3/8/8/8/8/8/4K3 w - - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 7), Square(E, 8)))
  let assert Error(game.InvalidPromotionPiece) = game.select_promotion(g1, King)
}

pub fn pawn_promotion_no_pending_test() {
  let g = game.new()
  let assert Error(game.NoPromotionPending) = game.select_promotion(g, Queen)
}

// ---- History navigation ----

pub fn navigate_to_start_test() {
  let g = game.new()
  let g =
    play_moves(g, [
      #(Square(E, 2), Square(E, 4)),
      #(Square(E, 7), Square(E, 5)),
    ])
  let assert 2 = list.length(g.history)
  let assert Ok(g_start) = game.navigate_to(g, 0)
  let assert 0 = list.length(g_start.history)
  let assert White = game.active_color(g_start)
}

pub fn navigate_to_move_1_test() {
  let g = game.new()
  let g =
    play_moves(g, [
      #(Square(E, 2), Square(E, 4)),
      #(Square(E, 7), Square(E, 5)),
      #(Square(G, 1), Square(F, 3)),
    ])
  let assert 3 = list.length(g.history)
  let assert Ok(g1) = game.navigate_to(g, 1)
  let assert 1 = list.length(g1.history)
  let assert Black = game.active_color(g1)
}

pub fn navigate_to_invalid_index_test() {
  let g = game.new()
  let assert Error(Nil) = game.navigate_to(g, 0)
  let assert Error(Nil) = game.navigate_to(g, -1)
}

// ---- Captured pieces ----

pub fn captured_by_white_test() {
  // White captures a black pawn
  let assert Ok(g) = game.from_fen("4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 4), Square(D, 5)))
  let captured = game.captured_by(g1, White)
  let assert 1 = list.length(captured)
  let assert [Piece(Pawn, Black)] = captured
}

// ---- Multi-move game (integration) ----

pub fn italian_game_opening_test() {
  // 1. e4 e5 2. Nf3 Nc6 3. Bc4
  let g = game.new()
  let g =
    play_moves(g, [
      #(Square(E, 2), Square(E, 4)),
      #(Square(E, 7), Square(E, 5)),
      #(Square(G, 1), Square(F, 3)),
      #(Square(B, 8), Square(C, 6)),
      #(Square(F, 1), Square(C, 4)),
    ])
  let assert 5 = list.length(g.history)
  let assert InProgress = game.outcome(g)
  let assert Black = game.active_color(g)
  let assert 3 = g.position.fullmove_number
}

// ---- Queenside castling in-game ----

pub fn queenside_castling_in_game_test() {
  let assert Ok(g) = game.from_fen("r3k3/8/8/8/8/8/8/4K3 b q - 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 8), Square(C, 8)))
  // Check rook moved from a8 to d8
  let assert Some(Piece(Rook, Black)) =
    board.piece_at(g1.position.board, Square(D, 8))
  let assert None = board.piece_at(g1.position.board, Square(A, 8))
  let assert Some(Piece(King, Black)) =
    board.piece_at(g1.position.board, Square(C, 8))
}

// ---- En passant capture in-game ----

pub fn en_passant_removes_pawn_test() {
  let assert Ok(g) = game.from_fen("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
  let assert Ok(g1) = game.apply_move(g, Move(Square(E, 5), Square(D, 6)))
  // The black pawn on d5 should be removed
  let assert None = board.piece_at(g1.position.board, Square(D, 5))
  // White pawn is on d6
  let assert Some(Piece(Pawn, White)) =
    board.piece_at(g1.position.board, Square(D, 6))
}
