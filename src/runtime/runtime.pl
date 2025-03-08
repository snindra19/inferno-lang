:- module(runtime, [run/2, run_file/2]).
:- use_module('../compiler/parser').
:- discontiguous runtime:execute/5.
:- discontiguous runtime:lookup_var/3.
:- discontiguous runtime:update_store/4.
:- discontiguous runtime:evaluate_expr/3.
:- discontiguous runtime:apply_operator/4.
:- discontiguous runtime:evaluate_boolean/3.
:- discontiguous runtime:debug_expr/2.
:- discontiguous runtime:debug_boolean/2.

% Main entry point to execute a program
run(SourceCode, Output) :-
   parser:parse(SourceCode, AST),
   empty_store(Store),
   execute(AST, Store, _, ReverseOutput, []),
   reverse(ReverseOutput, Output).

% Run from a file
run_file(Filename, Output) :-
   read_file_to_string(Filename, SourceCode, []),
   run(SourceCode, Output).

% Initialize an empty variable store
empty_store([]).

% Execute program AST node
execute(tree_program(Stmts), Store, FinalStore, Output, AccOutput) :-
   execute(Stmts, Store, FinalStore, Output, AccOutput).

% Execute statements
execute(tree_statements([]), Store, Store, Output, Output) :- !.
execute(tree_statements([Stmt|Rest]), Store, FinalStore, Output, AccOutput) :-
   execute(Stmt, Store, IntermStore, IntermOutput, AccOutput),
   execute(tree_statements(Rest), IntermStore, FinalStore, Output, IntermOutput).

% Execute assignment statement (integer)
execute(tree_assignment(Id, Expr), Store, NewStore, Output, Output) :-
   evaluate_expr(Expr, Store, Value),
   update_store(Id, Value, Store, NewStore).

% Execute string assignment
execute(tree_assignment_string(Id, Str), Store, NewStore, Output, Output) :-
   evaluate_expr(Str, Store, Value),
   update_store(Id, Value, Store, NewStore).

% Execute variable reassignment
execute(tree_assignment_update(Id, Expr), Store, NewStore, Output, Output) :-
   evaluate_expr(Expr, Store, Value),
   update_store(Id, Value, Store, NewStore).

% Execute if statement
execute(tree_if(Condition, ThenStmt), Store, FinalStore, Output, AccOutput) :-
   evaluate_boolean(Condition, Store, BoolValue),
   (BoolValue = true ->
       execute(ThenStmt, Store, FinalStore, Output, AccOutput)
   ;
       FinalStore = Store,
       Output = AccOutput
   ).

% Execute if statement with additional statement
execute(tree_if(Condition, ThenStmt, ElseStmt), Store, FinalStore, Output, AccOutput) :-
   evaluate_boolean(Condition, Store, BoolValue),
   (BoolValue = true ->
       execute(ThenStmt, Store, FinalStore, Output, AccOutput)
   ;
       execute(ElseStmt, Store, FinalStore, Output, AccOutput)
   ).

% Execute while loop
execute(tree_while(Condition, Body), Store, FinalStore, Output, AccOutput) :-
   evaluate_boolean(Condition, Store, BoolValue),
   (BoolValue = true ->
       execute(Body, Store, IntermStore, IntermOutput, AccOutput),
       execute(tree_while(Condition, Body), IntermStore, FinalStore, Output, IntermOutput)
   ;
       FinalStore = Store,
       Output = AccOutput
   ).

% Execute while loop with additional statement
execute(tree_while(Condition, Body, Next), Store, FinalStore, Output, AccOutput) :-
   evaluate_boolean(Condition, Store, BoolValue),
   (BoolValue = true ->
       execute(Body, Store, IntermStore, IntermOutput, AccOutput),
       execute(tree_while(Condition, Body), IntermStore, MidStore, MidOutput, IntermOutput),
       execute(Next, MidStore, FinalStore, Output, MidOutput)
   ;
       execute(Next, Store, FinalStore, Output, AccOutput)
   ).

% Execute repeat loop (used as for loop)
execute(tree_repeat(Count, Body), Store, FinalStore, Output, AccOutput) :-
   evaluate_expr(Count, Store, N),
   execute_repeat(N, Body, Store, FinalStore, Output, AccOutput).

% Execute repeat with additional statement
execute(tree_repeat(Count, Body, Next), Store, FinalStore, Output, AccOutput) :-
   evaluate_expr(Count, Store, N),
   execute_repeat(N, Body, Store, IntermStore, IntermOutput, AccOutput),
   execute(Next, IntermStore, FinalStore, Output, IntermOutput).

execute_repeat(0, _, Store, Store, Output, Output) :- !.
execute_repeat(N, Body, Store, FinalStore, Output, AccOutput) :-
   N > 0,
   execute(Body, Store, IntermStore, IntermOutput, AccOutput),
   N1 is N - 1,
   execute_repeat(N1, Body, IntermStore, FinalStore, Output, IntermOutput).

% Execute print statement
execute(tree_print(Str), Store, Store, [Value|Output], Output) :-
   evaluate_expr(Str, Store, Value).

% Execute print with additional statement
execute(tree_print(Str, Next), Store, FinalStore, [Value|IntermOutput], Output) :-
   evaluate_expr(Str, Store, Value),
   execute(Next, Store, FinalStore, IntermOutput, Output).

% Execute print identifier statement
execute(tree_print_identifier(Id), Store, Store, [Value|Output], Output) :-
   evaluate_expr(tree_expression_identifier(Id), Store, Value).

% Execute expression statement
execute(tree_expression_statement(Expr), Store, Store, Output, Output) :-
   evaluate_expr(Expr, Store, _).

% Variable store operations
lookup_var(tree_identifier(Id), Store, Value) :-
   member(Id-Value, Store), !.
lookup_var(tree_identifier(Id), _, _) :-
   format(string(Msg), "Variable ~w not found", [Id]),
   throw(error(Msg)).

update_store(tree_identifier(Id), Value, Store, NewStore) :-
   (select(Id-_, Store, Rest) ->
       NewStore = [Id-Value|Rest]
   ;
       NewStore = [Id-Value|Store]
   ).

% Expression evaluation
evaluate_expr(tree_expression_number(tree_number(N)), _, N) :- !.
evaluate_expr(tree_expression_identifier(Id), Store, Value) :- 
   lookup_var(Id, Store, Value), !.
evaluate_expr(tree_string(S), _, S) :- !.

% Arithmetic expression evaluation
evaluate_expr(tree_expression_arithmetic(Left, Op, Right), Store, Result) :-
   evaluate_expr(Left, Store, LeftValue),
   evaluate_expr(Right, Store, RightValue),
   apply_operator(Op, LeftValue, RightValue, Result).

% Ternary expression evaluation
evaluate_expr(tree_expression_ternary(Cond, TrueExpr, FalseExpr), Store, Result) :-
   evaluate_boolean(Cond, Store, BoolValue),
   (BoolValue = true -> 
       evaluate_expr(TrueExpr, Store, Result)
   ; 
       evaluate_expr(FalseExpr, Store, Result)
   ).

% Apply arithmetic operators
apply_operator(tree_operator_plus, A, B, C) :- C is A + B.
apply_operator(tree_operator_sub, A, B, C) :- C is A - B.
apply_operator(tree_operator_mul, A, B, C) :- C is A * B.
apply_operator(tree_operator_div, A, B, C) :- 
   (B =:= 0 -> 
       throw(error("Division by zero"))
   ; 
       C is A / B
   ).
apply_operator(tree_operator_power, A, B, C) :- C is A ** B.

% Boolean expression evaluation
evaluate_boolean(tree_boolean_equals(Left, Right), Store, Result) :-
   evaluate_expr(Left, Store, LeftValue),
   evaluate_expr(Right, Store, RightValue),
   (LeftValue =:= RightValue -> Result = true ; Result = false).

evaluate_boolean(tree_boolean_not_equals(Left, Right), Store, Result) :-
   evaluate_expr(Left, Store, LeftValue),
   evaluate_expr(Right, Store, RightValue),
   (LeftValue =\= RightValue -> Result = true ; Result = false).

evaluate_boolean(tree_boolean_less(Left, Right), Store, Result) :-
   evaluate_expr(Left, Store, LeftValue),
   evaluate_expr(Right, Store, RightValue),
   (LeftValue < RightValue -> Result = true ; Result = false).

evaluate_boolean(tree_boolean_greater(Left, Right), Store, Result) :-
   evaluate_expr(Left, Store, LeftValue),
   evaluate_expr(Right, Store, RightValue),
   (LeftValue > RightValue -> Result = true ; Result = false).

evaluate_boolean(tree_boolean_true, _, true).
evaluate_boolean(tree_boolean_false, _, false).

evaluate_boolean(tree_boolean_and(Left, Right), Store, Result) :-
   evaluate_boolean(Left, Store, LeftValue),
   evaluate_boolean(Right, Store, RightValue),
   (LeftValue = true, RightValue = true -> Result = true ; Result = false).

evaluate_boolean(tree_boolean_or(Left, Right), Store, Result) :-
   evaluate_boolean(Left, Store, LeftValue),
   evaluate_boolean(Right, Store, RightValue),
   (LeftValue = true ; RightValue = true -> Result = true ; Result = false).

evaluate_boolean(tree_boolean_not(Expr), Store, Result) :-
   evaluate_boolean(Expr, Store, Value),
   (Value = true -> Result = false ; Result = true).

% Debug predicates
debug_expr(Expr, Store) :-
   format("Evaluating: ~w~n", [Expr]),
   (evaluate_expr(Expr, Store, Value) ->
       format("Result: ~w~n", [Value])
   ;
       format("Failed to evaluate: ~w~n", [Expr])
   ).

debug_boolean(Expr, Store) :-
   format("Evaluating boolean: ~w~n", [Expr]),
   (evaluate_boolean(Expr, Store, Value) ->
       format("Result: ~w~n", [Value])
   ;
       format("Failed to evaluate boolean: ~w~n", [Expr])
   ).