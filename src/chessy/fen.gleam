// FEN (Forsyth-Edwards Notation) parsing and generation.
// FEN is the standard notation for describing chess positions.
// Example: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

import chessy/board.{type Board, type Position, Position}
import chessy/types.{
  type CastlingRights, type Color, type File, type Square, Bishop, Black,
  CastlingRights, King, Knight, Pawn, Piece, Queen, Rook, Square, White,
}
import gleam/dict
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

/// Errors that can occur during FEN parsing.
pub type FenError {
  InvalidFieldCount
  InvalidBoardLayout
  InvalidActiveColor
  InvalidCastlingRights
  InvalidEnPassantSquare
  InvalidHalfmoveClock
  InvalidFullmoveNumber
}

/// Parses a FEN string into a Position.
pub fn parse(fen: String) -> Result(Position, FenError) {
  let fields = string.split(fen, " ")
  case fields {
    [board_str, color_str, castling_str, ep_str, halfmove_str, fullmove_str] -> {
      use b <- try_result(parse_board(board_str))
      use color <- try_result(parse_active_color(color_str))
      use castling <- try_result(parse_castling_rights(castling_str))
      use ep <- try_result(parse_en_passant(ep_str))
      use halfmove <- try_result(parse_halfmove_clock(halfmove_str))
      use fullmove <- try_result(parse_fullmove_number(fullmove_str))
      Ok(Position(
        board: b,
        active_color: color,
        castling_rights: castling,
        en_passant_target: ep,
        halfmove_clock: halfmove,
        fullmove_number: fullmove,
      ))
    }
    _ -> Error(InvalidFieldCount)
  }
}

/// Converts a Position to a FEN string.
pub fn to_string(position: Position) -> String {
  let board_str = board_to_fen(position.board)
  let color_str = color_to_fen(position.active_color)
  let castling_str = castling_to_fen(position.castling_rights)
  let ep_str = en_passant_to_fen(position.en_passant_target)
  let halfmove_str = int.to_string(position.halfmove_clock)
  let fullmove_str = int.to_string(position.fullmove_number)
  board_str
  <> " "
  <> color_str
  <> " "
  <> castling_str
  <> " "
  <> ep_str
  <> " "
  <> halfmove_str
  <> " "
  <> fullmove_str
}

/// The FEN string for the standard starting position.
pub const starting_fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

// ---- Internal helpers ----

fn try_result(result: Result(a, e), next: fn(a) -> Result(b, e)) -> Result(b, e) {
  case result {
    Ok(value) -> next(value)
    Error(err) -> Error(err)
  }
}

fn parse_board(board_str: String) -> Result(Board, FenError) {
  let ranks = string.split(board_str, "/")
  case list.length(ranks) {
    8 -> parse_ranks(ranks, 8, board.empty_board())
    _ -> Error(InvalidBoardLayout)
  }
}

fn parse_ranks(
  ranks: List(String),
  rank_num: Int,
  b: Board,
) -> Result(Board, FenError) {
  case ranks {
    [] -> Ok(b)
    [rank_str, ..rest] -> {
      case parse_rank(rank_str, rank_num, 0, b) {
        Ok(new_board) -> parse_ranks(rest, rank_num - 1, new_board)
        Error(err) -> Error(err)
      }
    }
  }
}

fn parse_rank(
  rank_str: String,
  rank: Int,
  file_idx: Int,
  b: Board,
) -> Result(Board, FenError) {
  case string.pop_grapheme(rank_str) {
    Error(Nil) ->
      case file_idx {
        8 -> Ok(b)
        _ -> Error(InvalidBoardLayout)
      }
    Ok(#(char, rest)) -> {
      case char_to_piece(char) {
        Some(piece) -> {
          case types.file_from_index(file_idx) {
            Ok(file) -> {
              let square = Square(file, rank)
              let new_board = board.set_piece(b, square, piece)
              parse_rank(rest, rank, file_idx + 1, new_board)
            }
            Error(Nil) -> Error(InvalidBoardLayout)
          }
        }
        None -> {
          case int.parse(char) {
            Ok(skip) if skip >= 1 && skip <= 8 ->
              parse_rank(rest, rank, file_idx + skip, b)
            _ -> Error(InvalidBoardLayout)
          }
        }
      }
    }
  }
}

fn char_to_piece(char: String) -> Option(types.Piece) {
  case char {
    "K" -> Some(Piece(King, White))
    "Q" -> Some(Piece(Queen, White))
    "R" -> Some(Piece(Rook, White))
    "B" -> Some(Piece(Bishop, White))
    "N" -> Some(Piece(Knight, White))
    "P" -> Some(Piece(Pawn, White))
    "k" -> Some(Piece(King, Black))
    "q" -> Some(Piece(Queen, Black))
    "r" -> Some(Piece(Rook, Black))
    "b" -> Some(Piece(Bishop, Black))
    "n" -> Some(Piece(Knight, Black))
    "p" -> Some(Piece(Pawn, Black))
    _ -> None
  }
}

fn piece_to_char(piece: types.Piece) -> String {
  case piece.color, piece.kind {
    White, King -> "K"
    White, Queen -> "Q"
    White, Rook -> "R"
    White, Bishop -> "B"
    White, Knight -> "N"
    White, Pawn -> "P"
    Black, King -> "k"
    Black, Queen -> "q"
    Black, Rook -> "r"
    Black, Bishop -> "b"
    Black, Knight -> "n"
    Black, Pawn -> "p"
  }
}

fn parse_active_color(s: String) -> Result(Color, FenError) {
  case s {
    "w" -> Ok(White)
    "b" -> Ok(Black)
    _ -> Error(InvalidActiveColor)
  }
}

fn color_to_fen(color: Color) -> String {
  case color {
    White -> "w"
    Black -> "b"
  }
}

fn parse_castling_rights(s: String) -> Result(CastlingRights, FenError) {
  case s {
    "-" ->
      Ok(CastlingRights(
        white_kingside: False,
        white_queenside: False,
        black_kingside: False,
        black_queenside: False,
      ))
    _ -> parse_castling_chars(s, types.no_castling_rights())
  }
}

fn parse_castling_chars(
  s: String,
  rights: CastlingRights,
) -> Result(CastlingRights, FenError) {
  case string.pop_grapheme(s) {
    Error(Nil) -> Ok(rights)
    Ok(#(char, rest)) -> {
      case char {
        "K" ->
          parse_castling_chars(
            rest,
            CastlingRights(..rights, white_kingside: True),
          )
        "Q" ->
          parse_castling_chars(
            rest,
            CastlingRights(..rights, white_queenside: True),
          )
        "k" ->
          parse_castling_chars(
            rest,
            CastlingRights(..rights, black_kingside: True),
          )
        "q" ->
          parse_castling_chars(
            rest,
            CastlingRights(..rights, black_queenside: True),
          )
        _ -> Error(InvalidCastlingRights)
      }
    }
  }
}

fn castling_to_fen(rights: CastlingRights) -> String {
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

fn parse_en_passant(s: String) -> Result(Option(Square), FenError) {
  case s {
    "-" -> Ok(None)
    _ -> {
      case parse_square_string(s) {
        Ok(square) -> Ok(Some(square))
        Error(Nil) -> Error(InvalidEnPassantSquare)
      }
    }
  }
}

fn en_passant_to_fen(ep: Option(Square)) -> String {
  case ep {
    None -> "-"
    Some(square) -> square_to_string(square)
  }
}

fn parse_halfmove_clock(s: String) -> Result(Int, FenError) {
  case int.parse(s) {
    Ok(n) if n >= 0 -> Ok(n)
    _ -> Error(InvalidHalfmoveClock)
  }
}

fn parse_fullmove_number(s: String) -> Result(Int, FenError) {
  case int.parse(s) {
    Ok(n) if n >= 1 -> Ok(n)
    _ -> Error(InvalidFullmoveNumber)
  }
}

/// Parses a square string like "e4" into a Square.
pub fn parse_square_string(s: String) -> Result(Square, Nil) {
  case string.pop_grapheme(s) {
    Ok(#(file_char, rank_str)) -> {
      case types.file_from_string(file_char), int.parse(rank_str) {
        Ok(file), Ok(rank) if rank >= 1 && rank <= 8 -> Ok(Square(file, rank))
        _, _ -> Error(Nil)
      }
    }
    Error(Nil) -> Error(Nil)
  }
}

/// Converts a square to its string representation like "e4".
pub fn square_to_string(square: Square) -> String {
  types.file_to_string(square.file) <> int.to_string(square.rank)
}

fn board_to_fen(b: Board) -> String {
  [8, 7, 6, 5, 4, 3, 2, 1]
  |> list.map(fn(rank) { rank_to_fen(b, rank) })
  |> string.join("/")
}

fn rank_to_fen(b: Board, rank: Int) -> String {
  rank_to_fen_helper(b, rank, board.all_files(), 0, "")
}

fn rank_to_fen_helper(
  b: Board,
  rank: Int,
  files: List(File),
  empty_count: Int,
  acc: String,
) -> String {
  case files {
    [] ->
      case empty_count {
        0 -> acc
        n -> acc <> int.to_string(n)
      }
    [file, ..rest] -> {
      case dict.get(b, Square(file, rank)) {
        Ok(piece) -> {
          let prefix = case empty_count {
            0 -> acc
            n -> acc <> int.to_string(n)
          }
          rank_to_fen_helper(b, rank, rest, 0, prefix <> piece_to_char(piece))
        }
        Error(Nil) -> rank_to_fen_helper(b, rank, rest, empty_count + 1, acc)
      }
    }
  }
}
