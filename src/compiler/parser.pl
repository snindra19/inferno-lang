:- module(parser, [parse/2, expression/3]).
:- use_module(tokenizer).
:- table expression/3.

% Main parsing predicate that converts input text to AST
parse(Input, AST) :-
    tokenizer:scan(Input, Tokens),
    phrase(program(AST), Tokens).

% Program is a statement
program(tree_program(Stmts)) --> statements(Stmts).

% Parse a sequence of statements
statements(tree_statements([S])) --> statement(S).
statements(tree_statements([S|Rest])) --> statement(S), statements(tree_statements(Rest)).

% Parse individual statements
statement(tree_assignment(X,Y)) --> [int], identifier(X), [is], expression(Y).
statement(tree_assignment_string(X,Y)) --> [string], identifier(X), [is], string(Y).
statement(tree_assignment_string(X,Y)) --> identifier(X), [is], string(Y).
statement(tree_assignment_update(X,Y)) --> identifier(X), [is], expression(Y).  % Added for variable reassignment
statement(tree_if(X,Y))     --> [if], boolean(X), [then], statements(Y), [end].
statement(tree_while(X,Y))  --> [while], boolean(X), [do], statements(Y), [end].
statement(tree_repeat(X,Y)) --> [repeat], expression(X), [do], statements(Y), [end].
statement(tree_print(X)) --> [print], string(X).
statement(tree_print_identifier(X)) --> [print], identifier(X).
statement(tree_expression_statement(X)) --> expression(X).

% Additional statement variations to handle multiple statements
statement(tree_assignment(X,Y,Z)) --> [int], identifier(X), [is], expression(Y), statement(Z).
statement(tree_assignment_string(X,Y,Z)) --> [string], identifier(X), [is], string(Y), statement(Z).
statement(tree_assignment_update(X,Y,Z)) --> identifier(X), [is], expression(Y), statement(Z).  % Added for sequence
statement(tree_if(X,Y,Z)) --> [if], boolean(X), [then], statement(Y), statement(Z), [end].
statement(tree_while(X,Y,Z)) --> [while], boolean(X), [do], statement(Y), [end], statement(Z).
statement(tree_print(X,Y)) --> [print], string(X), statement(Y).

% Parse operators
operator(tree_operator_plus) --> [add].
operator(tree_operator_sub) --> [subtract].
operator(tree_operator_mul) --> [multiply].
operator(tree_operator_div) --> [divide].
operator(tree_operator_power) --> [power].

% Parse numbers
number(tree_number(X)) --> [X], { number(X) }.

% Parse strings
string(tree_string(X)) --> [string(X)].

% Boolean expressions
boolean(AST) --> boolean_or(AST).

boolean_or(AST) -->
    boolean_and(L), [or], boolean_or(R),
    { AST = tree_boolean_or(L, R) }.
boolean_or(AST) --> boolean_and(AST).

boolean_and(AST) -->
    boolean_not(L), [and], boolean_and(R),
    { AST = tree_boolean_and(L, R) }.
boolean_and(AST) --> boolean_not(AST).

boolean_not(tree_boolean_not(X)) --> [not], boolean_not(X).
boolean_not(AST) --> boolean_comparison(AST).

boolean_comparison(tree_boolean_equals(X,Y)) --> expression(X), [equals], expression(Y).
boolean_comparison(tree_boolean_not_equals(X,Y)) --> expression(X), [not], [equals], expression(Y).
boolean_comparison(tree_boolean_less(X,Y)) --> expression(X), [less], expression(Y).
boolean_comparison(tree_boolean_greater(X,Y)) --> expression(X), [greater], expression(Y).
boolean_comparison(tree_boolean_true) --> [true].
boolean_comparison(tree_boolean_false) --> [false].
boolean_comparison(AST) --> [open_paren], boolean(AST), [close_paren].

expression(AST) --> ternary_expression(AST).

% Ternary: condition ? true : false
ternary_expression(tree_expression_ternary(Cond, True, False)) -->
    comparison_expression(Cond),
    [conditional], expression(True), [colon], expression(False).
ternary_expression(AST) --> comparison_expression(AST).

% >, <, =
comparison_expression(tree_boolean_greater(L, R)) --> additive_expression(L), [greater], additive_expression(R).
comparison_expression(tree_boolean_less(L, R)) --> additive_expression(L), [less], additive_expression(R).
comparison_expression(tree_boolean_equals(L, R)) --> additive_expression(L), [equals], additive_expression(R).
comparison_expression(AST) --> additive_expression(AST).

% +, -
additive_expression(AST) --> multiplicative_expression(L), additive_part(L, AST).

additive_part(L, AST) -->
    ( [add]    -> { Op = tree_operator_plus }
    ; [subtract] -> { Op = tree_operator_sub } ),
    multiplicative_expression(R),
    { New = tree_expression_arithmetic(L, Op, R) },
    additive_part(New, AST).
additive_part(AST, AST) --> [].

% *, /
multiplicative_expression(AST) --> term(L), multiplicative_part(L, AST).

multiplicative_part(L, AST) -->
    ( [multiply] -> { Op = tree_operator_mul }
    ; [divide]   -> { Op = tree_operator_div }
    ; [power]    -> { Op = tree_operator_power } ),
    term(R),
    { New = tree_expression_arithmetic(L, Op, R) },
    multiplicative_part(New, AST).
multiplicative_part(AST, AST) --> [].

% (numbers, identifiers, parentheses)
term(tree_expression_number(N)) --> number(N).
term(tree_expression_identifier(ID)) --> identifier(ID).
term(AST) --> [open_paren], expression(AST), [close_paren].

% Parse identifiers
identifier(tree_identifier(X)) --> [X], { is_identifier(X), \+ tokenizer:reserved_word(X) }.

% Helper predicate to check if token is a valid identifier
is_identifier(X) :-
    ( string(X), string_chars(X, [First|_])
    ; atom(X), atom_chars(X, [First|_]) ),
    char_type(First, alpha).