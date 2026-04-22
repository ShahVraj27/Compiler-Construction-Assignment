#include <stdio.h>
#include <stdlib.h>
#include "y.tab.h"   /* yyparse(), YYSTYPE, token defines */

/* Declared in lex.yy.c */
extern FILE *yyin;
extern int   yylineno;

/* Declared in y.tab.c (yacc.y preamble) */
extern FILE *out_fp;

int main(int argc, char **argv)
{
    /* Open source file */
    if (argc > 1) {
        FILE *f = fopen(argv[1], "r");
        if (!f) {
            printf("Error: cannot open input file '%s'\n", argv[1]);
            return 1;
        }
        yyin = f;
    }

    /* Open output .ll file */
    const char *out_name = (argc > 2) ? argv[2] : "temp.ll";
    out_fp = fopen(out_name, "w");
    if (!out_fp) {
        printf("Error: cannot open output file '%s'\n", out_name);
        return 1;
    }

    /* Parse and generate LLVM IR */
    if (yyparse() == 0) {
        fprintf(stdout, "Compiled '%s' successfully\n",
                argc > 1 ? argv[1] : "<stdin>");
        fclose(out_fp);
        return 0;
    } else {
        fprintf(stdout, "Compilation failed\n");
        fclose(out_fp);
        return 1;
    }
}
