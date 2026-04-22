%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int yylex();
extern int yylineno;

/* out_fp is opened by driver.c before yyparse() is called */
FILE *out_fp;

void yyerror(const char *s) {
    fprintf(stdout, "Parse error: %s, lineno: %d\n", s, yylineno);
    exit(1);
}

/* ValType is also emitted into y.tab.h via %code requires below.
   The guard prevents a double-typedef when y.tab.c is compiled. */
#ifndef VALTYPE_DEFINED
#define VALTYPE_DEFINED
typedef enum { T_INT, T_STR } ValType;
#endif

static const char *type_name(ValType t) {
    return (t == T_INT) ? "int" : "str";
}

/* ===================== IMPORTANT INSTRUCTIONS =====================

All error messages MUST be printed EXACTLY as in the solution.

Use:
fprintf(stdout, ...);

DO NOT use stderr.

Use:
yylineno for line number

Required exact messages:

------------------------------------------------------------

fprintf(stdout, "Type error (line %d): '%s' requires integer operands\n",
        yylineno, op_symbol);

fprintf(stdout, "Type error (line %d): '+' requires both operands of the same type (got %s and %s)\n",
        yylineno, <left_type>, <right_type>);

fprintf(stdout, "Type error (line %d): '-' requires integer operands\n",
        yylineno);

fprintf(stdout, "Type error (line %d): '*' requires integer operands\n",
        yylineno);

fprintf(stdout, "Error (line %d): variable '%s' used before assignment\n",
        yylineno, $1);

fprintf(stdout, "Type error (line %d): comparison requires integer operands\n",
        yylineno);

fprintf(stdout, "Too many string literals (max %d)\n",
        MAX_STR_CONSTS);

------------------------------------------------------------

ANY mismatch will result in autograder failure.

==================================================================== */

/* =========================================================
 *  Symbol Table  (name -> register number + type)
 * ========================================================= */
typedef struct { char *name; int reg; ValType type; } Symbol;

static Symbol *symtab      = NULL;
static int     symtab_size = 0; // number of entries currently in symtab
static int     symtab_cap  = 0; // capacity of the symtab array; grows dynamically

static int new_reg()   { static int r = 1; return r++; }
static int new_label() { static int l = 0; return l++; }
static int lookup_var(const char *name) {
    for (int i = 0; i < symtab_size; i++)
        if (symtab[i].name && strcmp(symtab[i].name, name) == 0)
            // return symtab[i].reg;
            return i;
    return -1;
}
static ValType get_var_type(const int ndx) {
    return (ndx != -1) ? symtab[ndx].type : T_INT; // default to T_INT
}
static int get_var_reg(const int ndx) {
    return (ndx != -1) ? symtab[ndx].reg : -1;
}

/* Update an existing variable's register AND type in the symbol table.
   Called when an assignment changes the variable's type (type override).
   A fresh LLVM virtual register is allocated so the new alloca does not
   alias the old one — the old alloca becomes dead but the IR stays valid. 
*/

static int bind_var(const int ndx, ValType new_type) {
    /* TODO 1: 
    *  If ndx is -1, return -1 to indicate failure.
    *  Otherwise, allocate a new register, update the symbol table entry with the new register and type, and return the new register number.
    */
}

static int create_var(const char *name, ValType type) {
    /* TODO 2: 
     *   If a variable with the given name already exists, return its register.
     *   Otherwise, create a new register, add it to the symbol table, bind it and return the new register.
     * Implement a dynamic array for the symbol table, doubling its capacity when needed. 
     */
}

/* =========================================================
 *  String Constant Table
 *  Literals are collected during the parse and emitted as
 *  LLVM globals by emit_prologue() after yyparse() returns.
 * ========================================================= */
#define MAX_STR_CONSTS 256
static char *str_const_table[MAX_STR_CONSTS];
static int   str_const_count = 0;

/*
 * TODO 3 — Implement add_str_const(s).
 *   Store a heap copy of s in str_const_table[str_const_count]
 *   and return the index before incrementing str_const_count.
 *   Print an error message and call exit(1) if the table is full.
 *   Required exact message text:
 *     "Too many string literals (max %d)\n"
 */
static int add_str_const(const char *s) {
    /* YOUR CODE HERE */
    (void)s;
    return 0;
}

/* =========================================================
 *  Code Generation Utilities
 * ========================================================= */

/* Append src to dest, growing dest with realloc.
   dest may be NULL (treated as an empty string). */
char *smart_strcat(char *dest, const char *src) {
    if (!src) return dest;
    size_t dl = dest ? strlen(dest) : 0;
    size_t sl = strlen(src);
    char  *nd = realloc(dest, dl + sl + 1);
    if (!nd) { printf("Runtime error: realloc failed\n"); free(dest); return NULL; }
    memcpy(nd + dl, src, sl + 1);
    return nd;
}

/* Concatenate three code fragments into a new buffer. */
char *expr_code(char *op1, char *op2, const char *opr) {
    char *c = NULL;
    c = smart_strcat(c, op1);
    c = smart_strcat(c, op2);
    c = smart_strcat(c, opr);
    return c;
}

/*
 * Emit checked integer division/modulo code.
 * - Verifies both operands are integers.
 * - Emits runtime zero-divisor guard code and error path.
 * - Emits the requested integer op code (sdiv/srem) on safe path.
 */
static char *emit_checked_int_divmod(char *lhs_code, int lhs_reg, ValType lhs_type,
    char *rhs_code, int rhs_reg, ValType rhs_type,
    const char *op_symbol, const char *llvm_op,
    int result_reg) {
// Parameters: lhs_code is the code string for the left operand, and lhs_reg is the register number where the left operand's value is stored. Similarly for rhs_code and rhs_reg for the right operand. lhs_type and rhs_type indicate the types of the operands (T_INT or T_STR). op_symbol is a string like "/" or "%" used for error messages, and llvm_op is the corresponding LLVM instruction. result_reg is the register number where the final result should be stored.
    if (lhs_type != T_INT || rhs_type != T_INT) {
        fprintf(stdout,
            "Type error (line %d): '%s' requires integer operands\n",
            yylineno, op_symbol);
        exit(1);
    }
    char  tmp[512];
    int   r_is0      = new_reg();
    int   zero_label = new_label();
    int   perf_label = new_label();
    char *safe       = NULL;

    sprintf(tmp,
        "  %%r%d = icmp eq i32 %%r%d, 0\n"
        "  br i1 %%r%d, label %%L%d, label %%L%d\n"
        "L%d:\n",
        r_is0, rhs_reg, r_is0, zero_label, perf_label, zero_label);
    safe = smart_strcat(safe, tmp);

    sprintf(tmp,
        "  %%r%d = call i32 (i8*, ...) @printf("
        "i8* getelementptr inbounds ([16 x i8], [16 x i8]* @.div0str,"
        " i64 0, i64 0))\n", new_reg());
    safe = smart_strcat(safe, tmp);
    safe = smart_strcat(safe, "  call void @exit(i32 1)\n  unreachable\n");

    sprintf(tmp, "L%d:\n  %%r%d = %s i32 %%r%d, %%r%d\n",
            perf_label, result_reg, llvm_op, lhs_reg, rhs_reg);
    safe = smart_strcat(safe, tmp);
    /*TODO 4: free any dynamically allocated code strings after concatenating them into the final safe string to avoid memory leaks. 
    */
}
/*
 * TODO 5 — Implement emit_str_concat(reg_s1, reg_s2, &result_reg).
 *
 *   Generate LLVM IR that heap-concatenates two i8* strings:
 *     (a) generate code for @strlen on each operand 
 *     (b) generate code to add the two lengths      
 *     (c) generate code to add 1 for the null terminator
 *     (d) generate code for @malloc()  
 *     (e) generate code for @strcpy for the first string into the buffer
 *     (f) generate code for @strcat for the second string into the buffer
 *   Set *result_reg = r_buf and return the accumulated IR string.
 *
 *   Declarations already in emit_prologue:
 *     declare i64 @strlen(i8*)
 *     declare i8* @malloc(i64)
 *     declare i8* @strcpy(i8*, i8*)
 *     declare i8* @strcat(i8*, i8*)
 */
static char *emit_str_concat(int reg_s1, int reg_s2, int *result_reg) {
    /* YOUR CODE HERE */
}

/*
 * TODO 6 — Complete emit_prologue().
 *
 *   The skeleton below emits printf/puts/exit declarations and the
 *   two format-string globals.  You must add:
 *   (a) Four more runtime declarations:
 *         declare i64 @strlen(i8*)
 *         declare i8* @malloc(i64)
 *         declare i8* @strcpy(i8*, i8*)
 *         declare i8* @strcat(i8*, i8*)
 *   (b) One LLVM global per entry in str_const_table[]:
 *         @.sc<i> = private unnamed_addr constant [<len> x i8] c"<s>\00"
 *       where len = strlen(s) + 1 (includes the null terminator).
 */
char *emit_prologue(void) {
    char *p = NULL;

    p = smart_strcat(p, "declare i32 @printf(i8*, ...)\n");
    p = smart_strcat(p, "declare i32 @puts(i8*)\n");
    p = smart_strcat(p, "declare void @exit(i32)\n");
    /* (a) YOUR CODE HERE */

    p = smart_strcat(p, "\n");
    p = smart_strcat(p,
        "@.fmt_int = private unnamed_addr constant [4 x i8] c\"%d\\0A\\00\"\n");
    p = smart_strcat(p,
        "@.div0str = private unnamed_addr constant [16 x i8] "
        "c\"Division by 0!\\0A\\00\"\n");

    /* (b) YOUR CODE HERE */

    p = smart_strcat(p, "\ndefine i32 @main() {\n");
    p = smart_strcat(p, "entry:\n");
    return p;
}

char *emit_epilogue(void) {
    return strdup("  ret i32 0\n}\n");
}
%}

/* =========================================================
 *  %code requires — injected into y.tab.h so that ValType
 *  is visible to lex.l and driver.c via #include "y.tab.h".
 *  The guard prevents a double-typedef in y.tab.c.
 * ========================================================= */
%code requires {
#ifndef VALTYPE_DEFINED
#define VALTYPE_DEFINED
typedef enum { T_INT, T_STR } ValType;
#endif
}

/* =========================================================
 *  Semantic value union
 *
 *  The st struct already contains ValType type because the
 *  provided boilerplate (-, *, /, cond rules) uses it.
 *  You only need to add the missing union field below.
 * ========================================================= */
%union {
    int    num;    /* INTEGER literal value               */
    char  *id;     /* identifier lexeme (heap-allocated)  */
    /*
    * TODO 7 — Add a  char *str  field here for STRING tokens.
     */
    struct {
        int     reg;       /* virtual register holding the result */
        char   *code;      /* LLVM IR text for this sub-tree      */
        int     loc_label; /* label number (used by while)   */
        ValType type;      /* T_INT or T_STR  (already provided)  */
    } st;
}

%token <num> NUMBER
%token <id>  IDENT
/*
 * TODO 8 — Declare STRING as a token whose semantic value
 *           uses the str field:  %token <str> STRING
 */
%token       WHILE PRINT
%token       EQ NE LE GE

%type <st> expr cond stmt stmt_list block M N

%left  '+' '-'
%left  '*' '/' '%'

%%

program:
    stmt_list
    {
        if ($1.code) {
            char *p = emit_prologue();
            fprintf(out_fp, "%s", p);
            fprintf(out_fp, "%s", $1.code);
            char *e = emit_epilogue();
            fprintf(out_fp, "%s", e);
            free(p); free($1.code); free(e);
        }
    }
    ;

stmt_list:
      stmt_list stmt
    {
        $$.code      = smart_strcat($1.code, $2.code);
        free($2.code);
        $$.loc_label = $2.loc_label;
    }
    | stmt { $$ = $1; }
    ;

stmt:
    IDENT '=' expr ';'
    {
        char *temp = NULL;
        char  tmp1[512];
        int   symndx  = lookup_var($1);

        /* needs_alloca: true for first assignment OR type override */
        int needs_alloca = (symndx == -1)
                 || (get_var_type(symndx) != $3.type);

        int var_reg = (symndx == -1) ? create_var($1, $3.type)
                : needs_alloca    ? bind_var(symndx, $3.type)
                : get_var_reg(symndx);
        /* Type strings used for both alloca and store */
        const char *vt = ($3.type == T_INT) ? "i32"  : "i8*";
        const char *pt = ($3.type == T_INT) ? "i32*" : "i8**";

        /*
         * TODO 9 —
            * Implement the assignment statement code generation.
            * Hint: if needs_alloca is false, you should NOT emit a new alloca — the variable already has an alloca from a previous assignment. You only need to emit a store to update the variable's value.
            * Hint: you can use the vt and pt strings for both alloca and store instructions.
            * Example: if the variable is being assigned an integer for the first time, you would emit an alloca for i32 and a store of the form "store i32 %rX, i32* %rY". If the variable was previously assigned a string but is now being assigned an integer, you would emit a new alloca for i32 (type override) and a store of the form "store i32 %rX, i32* %rY", where %rY is the new register from bind_var.
            * If the variable was previously assigned an integer and is being assigned another integer, you dont have to do these.
            * Remember to free any dynamically allocated code strings at the end
            */
    }

    | PRINT expr ';'
    {
        char tmp[512];
        /*
         * TODO 10 — Emit the correct print call:
         *   T_INT  ->  call printf with @.fmt_int  (prints integer + newline)
         *   T_STR  ->  call @puts with the string pointer
         */
        sprintf(tmp,   /* placeholder: always prints as int */
            "  %%r%d = call i32 (i8*, ...) @printf("
            "i8* getelementptr ([4 x i8], [4 x i8]* @.fmt_int, i32 0, i32 0)"
            ", i32 %%r%d)\n",
            new_reg(), $2.reg);
        $$.code = smart_strcat($2.code, tmp);
        $$.type = $2.type;
    }

    | WHILE .../* TODO 11: Implement WHILE LOOP Grammar Rule with Markers */ 
    {
        /* The logic should be:
        * Use two markers, one to emit the jump code at the start of the loop body and one to mark the end of the loop body. The other marker is used to emit the jump code at the end of the loop body that jumps back to the condition check.
        *   stmt: emit code for the condition, then a conditional branch to either the loop body or the end label
        *       Replace the placeholder code below with your implementation.
        * Remember to free any dynamically allocated code strings after concatenating them into $$.code.
        */
    }
    ;

    /* TODO 12: Implement Markers for WHILE loop */


block:
      '{' stmt_list '}'  { $$ = $2; }
    | stmt               { $$ = $1; }
    ;

expr:
    /*
    * TODO 13 — Implement overloaded '+' but not for '-', '*', or '/'.
     *   Case 1  T_INT + T_INT  ->  emit  add i32,  set type T_INT.
     *   Case 2  T_STR + T_STR  ->  call emit_str_concat(), set type T_STR.
     *   Case 3  mixed types    ->  print a type error and exit(1).
        *   Required exact message text for Case 3:
        *     "Type error (line %d): '+' requires both operands of the same type (got %s and %s)\n"
     * Replace the placeholder below with your implementation.
     */
      expr '+' expr
    {
        char tmp[256];
        /* placeholder: only shows int-only add (does not handle strings). You have to complete it. */
        $$.reg  = new_reg();
        $$.type = T_INT;
        sprintf(tmp, "  %%r%d = add i32 %%r%d, %%r%d\n",
                $$.reg, $1.reg, $3.reg);
        $$.code = expr_code($1.code, $3.code, tmp);
        free($1.code); free($3.code);
    }
    | /* TODO 14: Implement - and *, like +
         * Required exact message texts in fprintf for type errors:
         *   "Type error (line %d): '-' requires integer operands\n"
         *   "Type error (line %d): '*' requires integer operands\n"
         */
    | expr '/' expr
    {
        /* TODO 15: 
        * Implement division with the same semantics as +, but also check for division by zero. Use the emit_checked_int_divmod() utility function provided above to emit the code for division with a zero check.
         * Hint: emit_checked_int_divmod() returns the full code string for the division operation, including the code for the operands. Just make sure to free the operand code strings after calling emit_checked_int_divmod() to avoid memory leaks.
         */
    }
    | NUMBER
    {
        $$.reg  = new_reg();
        $$.type = T_INT;
        char tmp[256];
        sprintf(tmp, "  %%r%d = add i32 0, %d\n", $$.reg, $1);
        $$.code = strdup(tmp);
    }
    /*
    * TODO 16 — Add a rule for STRING literals.
     *   (a) Use add_str_const($1) to register the literal; save the index.
     *   (b) Emit a getelementptr to get an i8* into a new register:
     *         %r<n> = getelementptr inbounds [<len> x i8],
     *                 [<len> x i8]* @.sc<idx>, i32 0, i32 0
     */
    | IDENT
    {
        int var_reg = lookup_var($1);
        /*
         * TODO 17 — Emit the correct load instruction and propagate type.
         * What should you do if the variable is not found in the symbol table?
         * If undeclared, print this exact message text and exit(1):
         *   "Error (line %d): variable '%s' used before assignment\n"
         *   T_INT  ->  %r<n> = load i32, i32* %r<slot>
         *   T_STR  ->  %r<n> = load i8*, i8** %r<slot>
         *   Also set $$.type = lookup_var_type($1).
         */
        $$.reg  = new_reg();
        $$.type = T_INT;   /* placeholder */
        char tmp[256];
        sprintf(tmp, "  %%r%d = load i32, i32* %%r%d\n", $$.reg, var_reg);
        $$.code = strdup(tmp);
        free($1);
    }
    | '(' expr ')'  { $$ = $2; }
    | expr '%' expr {
        /*TODO 18: Implement modulus operator. almost similar to division. 
         */
    }
    ;

cond:
      expr '<' expr
    {
        if ($1.type != T_INT || $3.type != T_INT) {
            fprintf(stdout,
                "Type error (line %d): comparison requires integer operands\n",
                yylineno);
            exit(1);
        }
        $$.reg  = new_reg();
        $$.type = T_INT;
        char tmp[256];
        sprintf(tmp, "  %%r%d = icmp slt i32 %%r%d, %%r%d\n",
                $$.reg, $1.reg, $3.reg);
        $$.code = expr_code($1.code, $3.code, tmp);
        free($1.code); free($3.code);
    }
    | /* TODO 19: Implement the other comparison operators: >, <=, >=, ==, != (as per lex.l)
     *   All comparisons require integer operands and produce an i1 result.
        *   Required exact message text when operands are not integers:
        *     "Type error (line %d): comparison requires integer operands\n"
    */
    
    ;

%%
