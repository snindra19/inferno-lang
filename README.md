# Inferno

Inferno is a procedural interpreted language built in SWI-Prolog. It compiles source code into an AST and evaluates it through a tree-walking interpreter.

---

## Features

- Integer and string types
- Arithmetic: `add`, `subtract`, `multiply`, `divide`, `power`
- Boolean logic: `and`, `or`, `not`
- Relational operators: `=`, `<`, `>`
- Variable declaration and reassignment
- `if-then` and `if-then-else` conditionals
- Ternary expressions
- `while` loop and `repeat N do` loop
- `print` for values and variables
- Division-by-zero error handling
- Single-line comments with `%`

---

## Prerequisites

- [SWI-Prolog 9.0+](https://www.swi-prolog.org/Download.html)
- Add `swipl` to your system PATH

---

## Installation

```bash
git clone https://github.com/snindra19/inferno-lang.git
cd inferno-lang
```

No build step required.

---

## Usage

Run any `.txt` program file with:

```bash
swipl -q -l src/runtime/runtime.pl -g "run_file('data/your_program.txt', O), maplist(writeln, O), halt."
```

Replace `your_program.txt` with the name of your file.

### Examples

```bash
swipl -q -l src/runtime/runtime.pl -g "run_file('data/arithmetic.txt', O), maplist(writeln, O), halt."
swipl -q -l src/runtime/runtime.pl -g "run_file('data/whiletest.txt', O), maplist(writeln, O), halt."
swipl -q -l src/runtime/runtime.pl -g "run_file('data/ifstatement.txt', O), maplist(writeln, O), halt."
```

---

## Language Syntax

### Variable Declaration

```
int x is 10
string name is "Inferno"
```

### Reassignment

```
x is x add 1
```

### Arithmetic

```
int result is x add y
int result is x multiply y
int result is x divide y
int result is x subtract y
int result is x power 2
```

### Conditionals

```
if x > y then
  print "x is greater"
end
```

```
if x = y then
  print "equal"
end
```

### While Loop

```
int counter is 1
while counter less 5 do
  print counter
  counter is counter add 1
end
```

### Repeat Loop

```
repeat 3 do
  print "looping"
end
```

### Boolean Operations

```
if x = y and y < z then
  print "both true"
end

if not x = z then
  print "not equal"
end
```

### Ternary Expression

```
int result is x > y ? x : y
```

### Print

```
print x
print "hello world"
```

### Comments

```
% this is a comment
int x is 5
```

---

## Project Structure

```
├── src/
│   ├── compiler/
│   │   ├── tokenizer.pl       # Lexical analysis
│   │   └── parser.pl          # DCG grammar + AST construction
│   └── runtime/
│       └── runtime.pl         # Tree-walking interpreter
├── data/                      # Sample programs
├── doc/                       # Grammar spec and presentation
└── README.md
```

---

## Sample Programs

| File | Description |
|------|-------------|
| `arithmetic.txt` | Basic arithmetic operations |
| `ifstatement.txt` | Conditional branching |
| `whiletest.txt` | While loop with counter |
| `repeat.txt` | Repeat loop |
| `boolean.txt` | Boolean logic with and/or/not |
| `andnotor.txt` | Combined boolean operators |
| `equality.txt` | Equality comparison |
| `truefalse.txt` | True/false literals |
| `stringassignment.txt` | String variables and printing |
| `assignment_test.txt` | Variable reassignment |

---

## Tech Stack

SWI-Prolog, Definite Clause Grammars (DCG)
