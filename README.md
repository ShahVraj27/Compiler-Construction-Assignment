# CS F363 – Compiler Construction
## Assignment 3: Typed Expressions, String Concatenation, and LLVM IR Generation

**Semester:** II 2025-26  |  **Max Marks:** 69  |  **Due:** (see Moodle)

---

### Overview

Assignment 3 extends the A2 expression grammar to **generate LLVM IR** that runs
directly via the `lli` interpreter.  Four features are added over A2:

| Feature | Description |
|---|---|
| **Typed variables** | Variables get their type from the most recent assignment. Re-assigning a different type is a **type override** — a fresh stack slot is allocated and the variable's entry in the symbol table is updated. |
| **Overloaded `+`** | `int + int` → arithmetic addition. `str + str` → heap-allocated concatenation. Mixed types → compile-time error. |
| **Modulo `%`** | Integer-only, division-by-zero guarded. Uses LLVM `srem`. |
| **`while` loop** | C-style `while (cond) { body }` with integer conditions. |

Reference: https://llvm.org/docs/LangRef.html

Compile and run workflow:

```
./a3_compiler input.txt out.ll   # compile source to LLVM IR
lli out.ll                    # interpret the IR
```

---

### Language Grammar

```
program   → stmt_list
stmt_list → stmt_list stmt | stmt
stmt      → IDENT '=' expr ';'        -- type of IDENT follows latest expr
           | 'print' expr ';'
           | 'while' '(' cond ')' block
block     → '{' stmt_list '}' | stmt
expr      → expr ('+' | '-' | '*' | '/' | '%') expr
           | NUMBER | STRING | IDENT | '(' expr ')'
cond      → expr ('<'|'>'|'<='|'>='|'=='|'!=') expr   -- int only
```

**Type override rule:** `x = 5; x = "hello";` is legal.  The second assignment
silently creates a fresh `alloca i8*` for `x` and updates `x`'s type to `T_STR`
in the symbol table.  The old `alloca i32` becomes dead code.

> **Caveat:** Type override is only safe in sequential (top-level) code.
> If a type override occurs inside a `while` body and the variable is
> read after the loop exits, the emitted LLVM IR will fail the SSA
> dominance check at runtime.

---

### How `ValType` is shared between files

`ValType` is declared inside a `%code requires { }` block in `yacc.y`.  Bison
injects this into the generated `y.tab.h`, so `lex.l` and `driver.c` get it
automatically via `#include "y.tab.h"` — no separate header file is needed.

---

### What You Must Implement

All required changes are marked with **TODO** comments — 2 in `lex.l`,
19 in `yacc.y` (TODOs 1–19).

### What You Must Implement

All required changes are marked with TODO comments in the template files.

In this assignment:

|---|--------|-------|-------------------|
| 1 | TODO 1 | lex.l | Add flex pattern definition for string literals. |
| 2 | TODO 2 | lex.l | Add scanner rule for string token,return STRING. |
| 3 | TODO 1 | yacc.y | Implement bind_var: handle invalid index, allocate fresh register, update symbol entry type/register, return new register. |
| 4 | TODO 2 | yacc.y | Implement create_var: reuse existing variable and create/bind a new entry. |
| 5 | TODO 3 | yacc.y | Implement add_str_const with bounds check and required error message. |
| 6 | TODO 4 | yacc.y | Complete  div/mod helper |
| 7 | TODO 5 | yacc.y | Implement emit_str_concat using strlen, malloc, strcpy, strcat; set output register. |
| 8 | TODO 6 | yacc.y | Complete emit_prologue  |
| 9 | TODO 7 | yacc.y | Add string semantic field in union. |
| 10 | TODO 8 | yacc.y | Declare STRING token with correct semantic type. |
| 11 | TODO 9 | yacc.y | Complete assignment codegen  |
| 12 | TODO 10 | yacc.y | Emit print call by type: printf for int, puts for string. |
| 13 | TODO 11 | yacc.y | Replace while placeholder with full grammar rule using markers. |
| 14 | TODO 12 | yacc.y | Implement marker productions for while loop control flow. |
| 15 | TODO 13 | yacc.y | Implement overloaded plus: int+int, str+str concat, mixed-type error. |
| 16 | TODO 14 | yacc.y | Implement - and * with integer-only checks and required messages. |
| 17 | TODO 15 | yacc.y | Implement / using the helper function and proper cleanup. |
| 18 | TODO 16 | yacc.y | Add STRING literal expression rule using add_str_const and getelementptr. |
| 19 | TODO 17 | yacc.y | Complete implementation of IDENT expression:  |
| 20 | TODO 18 | yacc.y | Implement modulus operator with same guarded integer semantics as division. |
| 21 | TODO 19 | yacc.y | Implement remaining comparison operators with integer-only checks. |

Suggested student workflow:
-----
Finish lex TODOs first.
Implement yacc TODOs in order.
Run tests after each small batch of changes.

---

### Test Case Summary

| Category | Number of Tests | Points per Test | Total Points | High-Level Coverage |
|---|---:|---:|---:|---|
| Positive | 4 | 1 | 4 | Correct code generation and execution for arithmetic, typing, expressions, and loop-based programs |
| Compile Error | 4 | 1 | 4 | Static error detection: type misuse, undeclared variables, and syntax issues |
| Runtime Error | 2 | 1 | 2 | Runtime safety/error behavior for invalid execution paths |
| Practice (Ungraded) | 2 | — | — | Extra end-to-end practice on language features and control flow |

**Total graded test points: 11**

---

### LLVM IR Quick Reference

| Operation | IR |
|---|---|
| Alloca int | `%rN = alloca i32` |
| Alloca str | `%rN = alloca i8*` |
| Store int | `store i32 %rV, i32* %rS` |
| Store str | `store i8* %rV, i8** %rS` |
| Load int | `%rN = load i32, i32* %rS` |
| Load str | `%rN = load i8*, i8** %rS` |
| Int add | `%rN = add i32 %rA, %rB` |
| Int modulo | `%rN = srem i32 %rA, %rB` |
| Strlen | `%rN = call i64 @strlen(i8* %rS)` |
| Malloc | `%rN = call i8* @malloc(i64 %rLen)` |
| Strcpy | `%rN = call i8* @strcpy(i8* %rDst, i8* %rSrc)` |
| Strcat | `%rN = call i8* @strcat(i8* %rDst, i8* %rSrc)` |
| Print int | `call i32 (i8*,...) @printf(i8* getelementptr ([4 x i8], [4 x i8]* @.fmt_int, i32 0, i32 0), i32 %rV)` |
| Print str | `call i32 @puts(i8* %rV)` |
| String global | `@.sc0 = private unnamed_addr constant [6 x i8] c"hello\00"` |
| GEP to i8* | `%rN = getelementptr inbounds [6 x i8], [6 x i8]* @.sc0, i32 0, i32 0` |

> **LLVM ≥ 15 note:** If `lli` complains about typed pointers, run:
> `lli -opaque-pointers=0 out.ll`

---

### Submission and Evaluation

Submit only your modified `lex.l` and `yacc.y`.
Do not include `driver.c`, the Makefile, or any test-case files.

Your code will be evaluated in an Ubuntu 24.04.1 system with LLVM 18.1.3 (lli --version), gcc 13.3.0, bison 3.8.2 and flex 2.6.4.

------------------------------------------------------------

IMPORTANT: ERROR OUTPUT FORMAT (VERY STRICT)

All error messages must EXACTLY match the format specified in template/yacc.y.

You MUST:
- use fprintf(stdout, ...)
- use yylineno for line numbers
- match the format strings exactly (including spaces, punctuation, and wording)

Even a small mismatch will cause the autograder to mark your answer incorrect.

Refer to template/yacc.y for the exact required formats.

------------------------------------------------------------
