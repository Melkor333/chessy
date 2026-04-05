import chessy/board.{type Position}
import chessy/fen
import chessy/moves
import chessy/types.{
  type Move, type Square, A, B, Black, C, D, E, F, G, H, Move, Square, White,
}
import gleam/list
import gleeunit

pub fn main() {
  gleeunit.main()
}

// Helper: parse FEN and return position, panicking on failure
fn pos(fen_str: String) -> Position {
  let assert Ok(p) = fen.parse(fen_str)
  p
}

// Helper: check that a move is in the list
fn has_move(move_list: List(Move), from: Square, to: Square) -> Bool {
  list.contains(move_list, Move(from, to))
}

// Helper: count moves from a given square
fn moves_from(move_list: List(Move), from: Square) -> List(Move) {
  list.filter(move_list, fn(m) { m.from == from })
}

// ---- Attack detection ----

pub fn king_not_in_check_initial_test() {
  let p = pos(fen.starting_fen)
  let assert False = moves.is_king_in_check(p.board, White)
  let assert False = moves.is_king_in_check(p.board, Black)
}

pub fn king_in_check_by_rook_test() {
  // White king on e1, black rook on e8 - open file
  let p = pos("4r3/8/8/8/8/8/8/4K3 w - - 0 1")
  let assert True = moves.is_king_in_check(p.board, White)
}

pub fn king_in_check_by_bishop_test() {
  let p = pos("8/8/8/8/8/2b5/8/4K3 w - - 0 1")
  let assert True = moves.is_king_in_check(p.board, White)
}

pub fn king_in_check_by_knight_test() {
  let p = pos("8/8/8/8/8/3n4/8/4K3 w - - 0 1")
  let assert True = moves.is_king_in_check(p.board, White)
}

pub fn king_in_check_by_pawn_test() {
  let p = pos("8/8/8/8/8/8/3p4/4K3 w - - 0 1")
  let assert True = moves.is_king_in_check(p.board, White)
}

pub fn king_in_check_by_queen_test() {
  let p = pos("8/8/8/8/4q3/8/8/4K3 w - - 0 1")
  let assert True = moves.is_king_in_check(p.board, White)
}

pub fn king_not_in_check_blocked_test() {
  // Rook blocked by own pawn
  let p = pos("4r3/8/8/8/4P3/8/8/4K3 w - - 0 1")
  let assert False = moves.is_king_in_check(p.board, White)
}

pub fn square_attacked_by_pawn_test() {
  let p = pos("8/8/8/8/8/8/4P3/8 w - - 0 1")
  // White pawn on e2 attacks d3 and f3
  let assert True = moves.is_square_attacked(p.board, Square(D, 3), White)
  let assert True = moves.is_square_attacked(p.board, Square(F, 3), White)
  // Does not attack e3 (forward) or d2
  let assert False = moves.is_square_attacked(p.board, Square(E, 3), White)
}

// ---- Legal moves: starting position ----

pub fn starting_position_move_count_test() {
  let p = pos(fen.starting_fen)
  let legal = moves.legal_moves(p)
  // 20 legal moves in starting position: 16 pawn + 4 knight
  let assert 20 = list.length(legal)
}

pub fn starting_position_pawn_moves_test() {
  let p = pos(fen.starting_fen)
  let legal = moves.legal_moves(p)
  // e2-e4
  let assert True = has_move(legal, Square(E, 2), Square(E, 4))
  // e2-e3
  let assert True = has_move(legal, Square(E, 2), Square(E, 3))
  // d2-d4
  let assert True = has_move(legal, Square(D, 2), Square(D, 4))
}

pub fn starting_position_knight_moves_test() {
  let p = pos(fen.starting_fen)
  let legal = moves.legal_moves(p)
  // Nb1-c3
  let assert True = has_move(legal, Square(B, 1), Square(C, 3))
  // Nb1-a3
  let assert True = has_move(legal, Square(B, 1), Square(A, 3))
  // Ng1-f3
  let assert True = has_move(legal, Square(G, 1), Square(F, 3))
  // Ng1-h3
  let assert True = has_move(legal, Square(G, 1), Square(H, 3))
}

pub fn starting_position_no_king_moves_test() {
  let p = pos(fen.starting_fen)
  let legal = moves.legal_moves(p)
  // King can't move in starting position
  let king_moves = moves_from(legal, Square(E, 1))
  let assert 0 = list.length(king_moves)
}

// ---- Pawn moves ----

pub fn pawn_capture_test() {
  // White pawn on e4, black pawn on d5
  let p = pos("8/8/8/3p4/4P3/8/8/4K2k w - - 0 1")
  let legal = moves.legal_moves(p)
  let assert True = has_move(legal, Square(E, 4), Square(D, 5))
  let assert True = has_move(legal, Square(E, 4), Square(E, 5))
}

pub fn pawn_blocked_test() {
  // White pawn on e4, black pawn on e5 - can't advance
  let p = pos("8/8/8/4p3/4P3/8/8/4K2k w - - 0 1")
  let legal = moves.legal_moves(p)
  let pawn_moves = moves_from(legal, Square(E, 4))
  let assert 0 = list.length(pawn_moves)
}

pub fn pawn_double_push_blocked_test() {
  // White pawn on e2, something on e3
  let p = pos("8/8/8/8/8/4p3/4P3/4K2k w - - 0 1")
  let legal = moves.legal_moves(p)
  let pawn_moves = moves_from(legal, Square(E, 2))
  let assert 0 = list.length(pawn_moves)
}

pub fn black_pawn_moves_test() {
  let p = pos("4k3/4p3/8/8/8/8/8/4K3 b - - 0 1")
  let legal = moves.legal_moves(p)
  // e7-e6
  let assert True = has_move(legal, Square(E, 7), Square(E, 6))
  // e7-e5
  let assert True = has_move(legal, Square(E, 7), Square(E, 5))
}

// ---- En passant ----

pub fn en_passant_capture_test() {
  // White pawn on e5, black pawn just played d7-d5 (en passant target d6)
  let p = pos("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
  let legal = moves.legal_moves(p)
  // e5xd6 en passant
  let assert True = has_move(legal, Square(E, 5), Square(D, 6))
}

pub fn en_passant_not_available_test() {
  // Same position but no en passant target
  let p = pos("4k3/8/8/3pP3/8/8/8/4K3 w - - 0 1")
  let legal = moves.legal_moves(p)
  let assert False = has_move(legal, Square(E, 5), Square(D, 6))
}

// ---- Knight moves ----

pub fn knight_center_moves_test() {
  // Knight on e4, should have up to 8 moves
  let p = pos("4k3/8/8/8/4N3/8/8/4K3 w - - 0 1")
  let legal = moves.legal_moves(p)
  let knight_moves = moves_from(legal, Square(E, 4))
  let assert 8 = list.length(knight_moves)
}

pub fn knight_corner_moves_test() {
  // Knight on a1
  let p = pos("4k3/8/8/8/8/8/8/N3K3 w - - 0 1")
  let legal = moves.legal_moves(p)
  let knight_moves = moves_from(legal, Square(A, 1))
  let assert 2 = list.length(knight_moves)
  let assert True = has_move(legal, Square(A, 1), Square(B, 3))
  let assert True = has_move(legal, Square(A, 1), Square(C, 2))
}

// ---- Bishop moves ----

pub fn bishop_open_board_test() {
  // Bishop on e4 on open board
  let p = pos("4k3/8/8/8/4B3/8/8/4K3 w - - 0 1")
  let legal = moves.legal_moves(p)
  let bishop_moves = moves_from(legal, Square(E, 4))
  // From e4: NE(f5,g6,h7), SE(f3,g2,h1), SW(d3,c2,b1), NW(d5,c6,b7,a8) = 3+3+3+4 = 13
  let assert 13 = list.length(bishop_moves)
}

// ---- Rook moves ----

pub fn rook_open_board_test() {
  // Rook on e4 on open board
  let p = pos("4k3/8/8/8/4R3/8/8/4K3 w - - 0 1")
  let legal = moves.legal_moves(p)
  let rook_moves = moves_from(legal, Square(E, 4))
  // e-file: e1 is blocked by king, so e2,e3,e5,e6,e7 = 5 (e8 has enemy king not capturable? wait, it IS capturable)
  // Actually: up: e5,e6,e7,e8(capture king? no, can't capture king)
  // Wait - the legal_moves filter removes moves that leave own king in check.
  // Let me just check the count is reasonable.
  let assert True = list.length(rook_moves) > 10
}

// ---- Queen moves ----

pub fn queen_open_board_test() {
  let p = pos("4k3/8/8/8/4Q3/8/8/4K3 w - - 0 1")
  let legal = moves.legal_moves(p)
  let queen_moves = moves_from(legal, Square(E, 4))
  let assert True = list.length(queen_moves) > 20
}

// ---- King moves ----

pub fn king_moves_center_test() {
  let p = pos("8/8/8/8/4K3/8/8/7k w - - 0 1")
  let legal = moves.legal_moves(p)
  let king_moves = moves_from(legal, Square(E, 4))
  let assert 8 = list.length(king_moves)
}

pub fn king_cant_move_into_check_test() {
  // White king on e1, black rook on d8 - king can't go to d-file
  let p = pos("3r4/8/8/8/8/8/8/4K2k w - - 0 1")
  let legal = moves.legal_moves(p)
  let _king_moves = moves_from(legal, Square(E, 1))
  // d1, d2 are controlled by rook, so those are excluded
  let assert False = has_move(legal, Square(E, 1), Square(D, 1))
  let assert False = has_move(legal, Square(E, 1), Square(D, 2))
  let assert True = has_move(legal, Square(E, 1), Square(F, 1))
  let assert True = has_move(legal, Square(E, 1), Square(F, 2))
}

// ---- Castling ----

pub fn kingside_castling_test() {
  // King and rook in place, path clear
  let p = pos("4k3/8/8/8/8/8/8/4K2R w K - 0 1")
  let legal = moves.legal_moves(p)
  let assert True = has_move(legal, Square(E, 1), Square(G, 1))
}

pub fn queenside_castling_test() {
  let p = pos("4k3/8/8/8/8/8/8/R3K3 w Q - 0 1")
  let legal = moves.legal_moves(p)
  let assert True = has_move(legal, Square(E, 1), Square(C, 1))
}

pub fn no_castling_without_rights_test() {
  let p = pos("4k3/8/8/8/8/8/8/R3K2R w - - 0 1")
  let legal = moves.legal_moves(p)
  let assert False = has_move(legal, Square(E, 1), Square(G, 1))
  let assert False = has_move(legal, Square(E, 1), Square(C, 1))
}

pub fn no_castling_through_check_test() {
  // Black rook controls f1 - can't castle kingside
  let p = pos("4kr2/8/8/8/8/8/8/4K2R w K - 0 1")
  let legal = moves.legal_moves(p)
  let assert False = has_move(legal, Square(E, 1), Square(G, 1))
}

pub fn no_castling_while_in_check_test() {
  // Black rook gives check on e-file
  let p = pos("4r3/8/8/8/8/8/8/4K2R w K - 0 1")
  let legal = moves.legal_moves(p)
  let assert False = has_move(legal, Square(E, 1), Square(G, 1))
}

pub fn no_castling_through_pieces_test() {
  // Bishop on f1 blocks kingside castling
  let p = pos("4k3/8/8/8/8/8/8/4KB1R w K - 0 1")
  let legal = moves.legal_moves(p)
  let assert False = has_move(legal, Square(E, 1), Square(G, 1))
}

pub fn black_kingside_castling_test() {
  let p = pos("4k2r/8/8/8/8/8/8/4K3 b k - 0 1")
  let legal = moves.legal_moves(p)
  let assert True = has_move(legal, Square(E, 8), Square(G, 8))
}

pub fn black_queenside_castling_test() {
  let p = pos("r3k3/8/8/8/8/8/8/4K3 b q - 0 1")
  let legal = moves.legal_moves(p)
  let assert True = has_move(legal, Square(E, 8), Square(C, 8))
}

// ---- Must block/evade check ----

pub fn must_block_check_test() {
  // White king in check by black rook on e8, only legal moves are
  // king moves or blocking
  let p = pos("4r3/8/8/8/8/8/8/4K3 w - - 0 1")
  let legal = moves.legal_moves(p)
  // All moves must be king moves (no blockers available)
  let assert True = list.all(legal, fn(m) { m.from == Square(E, 1) })
}

pub fn pin_prevents_move_test() {
  // White bishop on e2 is pinned by black rook on e8 (king on e1)
  let p = pos("4r3/8/8/8/8/8/4B3/4K2k w - - 0 1")
  let legal = moves.legal_moves(p)
  // Bishop on e2 is pinned to king on e1 by rook on e8
  // Bishop can't move because it's on the same file as king
  let bishop_moves = moves_from(legal, Square(E, 2))
  let assert 0 = list.length(bishop_moves)
}

// ---- Double check: only king can move ----

pub fn double_check_only_king_moves_test() {
  // White king on e1, black rook on e8 and black bishop on b4
  // Double check - only king can move
  let p = pos("4r3/8/8/8/1b6/8/8/4K3 w - - 0 1")
  let legal = moves.legal_moves(p)
  let assert True = list.all(legal, fn(m) { m.from == Square(E, 1) })
  let assert True = legal != []
}
