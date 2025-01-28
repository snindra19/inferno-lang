:- module(tokenizer, [scan/2, token_type/2]).
:- discontiguous tokenizer:token_type/2.

scan(Input, Tokens) :-
    string_chars(Input, Chars),
    catch(scan_chars(Chars, [], Tokens), error(E), handle_scan_error(E)), !.

handle_scan_error(malformed_number) :- !, throw(invalid_token).
handle_scan_error(unterminated_string) :- !, throw(invalid_string).
handle_scan_error(E) :- throw(E).

is_space(C) :- member(C, [' ', '\t', '\n', '\r']), !.

scan_chars([], Acc, Tokens) :- !, reverse(Acc, Tokens).
scan_chars(['%'|Rest], Acc, Tokens) :- 
    skip_comment(Rest, AfterComment),
    scan_chars(AfterComment, Acc, Tokens).
scan_chars([C|Rest], Acc, Tokens) :-
    is_space(C), !,
    scan_chars(Rest, Acc, Tokens).
scan_chars(Chars, Acc, Tokens) :-
    process_next_token(Chars, Token, Remaining),
    scan_chars(Remaining, [Token|Acc], Tokens).

skip_comment([], []) :- !.
skip_comment(['\n'|Rest], Rest) :- !.
skip_comment([_|Rest], Result) :- skip_comment(Rest, Result).

% Process operators like +, -, etc.
process_next_token([C|Rest], Token, Rest) :-
    operator_token(C, Token), !.

% Process identifiers and reserved words
process_next_token([A|Rest], Token, Remaining) :-
    char_type(A, alpha), !,
    extract_identifier([A|Rest], Chars, Remaining),
    string_chars(Word, Chars),
    atom_string(AtomWord, Word),
    (reserved_word(AtomWord) -> 
        Token = AtomWord 
    ; 
        Token = AtomWord
    ).

% Process numbers
process_next_token([D|Rest], Number, Remaining) :-
    char_type(D, digit), !,
    extract_number([D|Rest], NumChars, Remaining),
    number_chars(Number, NumChars).

% Process negative numbers
process_next_token(['-', D|Rest], Number, Remaining) :-
    char_type(D, digit), !,
    extract_number(['-', D|Rest], NumChars, Remaining),
    number_chars(Number, NumChars).

% Process character literals
process_next_token(['\'', C, '\''|Rest], char(C), Rest) :- !.

% Process string literals
process_next_token(['"'|Rest], string(StringValue), Remaining) :-
    !,
    parse_string(Rest, StringChars, Remaining),
    string_chars(StringValue, StringChars).

% Handle unexpected characters
process_next_token([C|_], _, _) :-
    throw(error(unexpected_character(C))).

% Map operators to tokens
operator_token('+', add) :- !.
operator_token('-', subtract) :- !.
operator_token('*', multiply) :- !.
operator_token('/', divide) :- !.
operator_token('^', power) :- !.
operator_token('=', equals) :- !.
operator_token('<', less) :- !.
operator_token('>', greater) :- !.
operator_token('(', open_paren) :- !.
operator_token(')', close_paren) :- !.
operator_token('{', open_brace) :- !.
operator_token('}', close_brace) :- !.
operator_token('[', open_bracket) :- !.
operator_token(']', close_bracket) :- !.
operator_token(';', semicolon) :- !.
operator_token(':', colon) :- !.
operator_token(',', comma) :- !.
operator_token('.', dot) :- !.
operator_token('!', not) :- !.
operator_token('&', and) :- !.
operator_token('|', or) :- !.
operator_token('?', conditional) :- !.
operator_token('@', at) :- !.
operator_token('#', hash) :- !.

% Extract numbers
extract_number(Chars, NumChars, Rest) :-
    take_while(Chars, is_digit_char, NumChars, Rest),
    (Rest = [Alpha|_], char_type(Alpha, alpha) ->
        throw(error(malformed_number))
    ; true), !.

% String parsing
parse_string([], _, _) :- throw(error(unterminated_string)), !.
parse_string(['"'|Rest], [], Rest) :- !.
parse_string(['\\', C|Rest], [Escaped|Str], FinalRest) :- !,
    escape_sequence(C, Escaped),
    parse_string(Rest, Str, FinalRest).
parse_string([C|Rest], [C|Str], FinalRest) :- 
    parse_string(Rest, Str, FinalRest), !.

escape_sequence('n', '\n') :- !.
escape_sequence('t', '\t') :- !.
escape_sequence('r', '\r') :- !.
escape_sequence('"', '"') :- !.
escape_sequence('\\', '\\') :- !.

extract_identifier(Chars, IdChars, Rest) :-
    take_while(Chars, is_id_char, IdChars, Rest), !.

take_while([], _, [], []) :- !.
take_while([C|Rest], Pred, [C|Taken], Remaining) :-
    call(Pred, C), !,
    take_while(Rest, Pred, Taken, Remaining).
take_while(Rest, _, [], Rest) :- !.

is_digit_char(C) :- char_type(C, digit), !.
is_digit_char('.') :- !.

is_id_char(C) :- char_type(C, alnum), !.
is_id_char('_') :- !.

% Reserved words
reserved_word(function).
reserved_word(if).
reserved_word(elsif).
reserved_word(then).
reserved_word(else).
reserved_word(end).
reserved_word(while).
reserved_word(do).
reserved_word(repeat).
reserved_word(until).
reserved_word(int).
reserved_word(print).
reserved_word(return).
reserved_word(break).
reserved_word(continue).
reserved_word(true).
reserved_word(false).
reserved_word(nil).
reserved_word(is).