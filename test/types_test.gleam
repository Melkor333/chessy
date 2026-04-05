import chessy/types.{A, B, Black, C, D, E, F, G, H, Square, White}
import gleeunit

pub fn main() {
  gleeunit.main()
}

// ---- opposite_color ----

pub fn opposite_color_white_test() {
  let assert Black = types.opposite_color(White)
}

pub fn opposite_color_black_test() {
  let assert White = types.opposite_color(Black)
}

// ---- file_to_index ----

pub fn file_to_index_all_test() {
  let assert 0 = types.file_to_index(A)
  let assert 1 = types.file_to_index(B)
  let assert 2 = types.file_to_index(C)
  let assert 3 = types.file_to_index(D)
  let assert 4 = types.file_to_index(E)
  let assert 5 = types.file_to_index(F)
  let assert 6 = types.file_to_index(G)
  let assert 7 = types.file_to_index(H)
}

// ---- file_from_index ----

pub fn file_from_index_valid_test() {
  let assert Ok(A) = types.file_from_index(0)
  let assert Ok(D) = types.file_from_index(3)
  let assert Ok(H) = types.file_from_index(7)
}

pub fn file_from_index_invalid_test() {
  let assert Error(Nil) = types.file_from_index(-1)
  let assert Error(Nil) = types.file_from_index(8)
}

// ---- is_valid_rank ----

pub fn is_valid_rank_test() {
  let assert True = types.is_valid_rank(1)
  let assert True = types.is_valid_rank(8)
  let assert False = types.is_valid_rank(0)
  let assert False = types.is_valid_rank(9)
}

// ---- is_valid_square ----

pub fn is_valid_square_test() {
  let assert True = types.is_valid_square(Square(A, 1))
  let assert True = types.is_valid_square(Square(H, 8))
  let assert False = types.is_valid_square(Square(A, 0))
  let assert False = types.is_valid_square(Square(H, 9))
}

// ---- square_from_indices ----

pub fn square_from_indices_valid_test() {
  let assert Ok(Square(A, 1)) = types.square_from_indices(0, 1)
  let assert Ok(Square(H, 8)) = types.square_from_indices(7, 8)
  let assert Ok(Square(E, 4)) = types.square_from_indices(4, 4)
}

pub fn square_from_indices_invalid_test() {
  let assert Error(Nil) = types.square_from_indices(-1, 1)
  let assert Error(Nil) = types.square_from_indices(8, 1)
  let assert Error(Nil) = types.square_from_indices(0, 0)
  let assert Error(Nil) = types.square_from_indices(0, 9)
}

// ---- castling_rights constructors ----

pub fn all_castling_rights_test() {
  let rights = types.all_castling_rights()
  let assert True = rights.white_kingside
  let assert True = rights.white_queenside
  let assert True = rights.black_kingside
  let assert True = rights.black_queenside
}

pub fn no_castling_rights_test() {
  let rights = types.no_castling_rights()
  let assert False = rights.white_kingside
  let assert False = rights.white_queenside
  let assert False = rights.black_kingside
  let assert False = rights.black_queenside
}

// ---- file_to_string / file_from_string ----

pub fn file_to_string_test() {
  let assert "a" = types.file_to_string(A)
  let assert "e" = types.file_to_string(E)
  let assert "h" = types.file_to_string(H)
}

pub fn file_from_string_valid_test() {
  let assert Ok(A) = types.file_from_string("a")
  let assert Ok(E) = types.file_from_string("e")
  let assert Ok(H) = types.file_from_string("h")
}

pub fn file_from_string_invalid_test() {
  let assert Error(Nil) = types.file_from_string("x")
  let assert Error(Nil) = types.file_from_string("A")
  let assert Error(Nil) = types.file_from_string("")
}
