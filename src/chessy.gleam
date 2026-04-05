/// Chessy - A chess engine library for Gleam.
///
/// ## Quick start
///
/// ```gleam
/// import chessy/game
/// import chessy/types.{Move, Square, E}
///
/// let g = game.new()
/// let assert Ok(g) = game.apply_move(g, Move(Square(E, 2), Square(E, 4)))
/// ```
///
/// ## Modules
///
/// - `chessy/types` - Core types: Color, PieceKind, Square, Piece, Move, etc.
/// - `chessy/board` - Board representation and Position type
/// - `chessy/game`  - Game entity, apply_move, outcome detection
/// - `chessy/moves` - Attack detection and legal move generation
/// - `chessy/fen`   - FEN parsing and serialization
/// - `chessy/pgn`   - PGN export
pub fn main() {
  Nil
}
