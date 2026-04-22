%{
#include "y.tab.h"   /* token defines, YYSTYPE, and ValType (via %code requires) */
#include <string.h>
%}
%option yylineno

digit   [0-9]+
id      [a-zA-Z_][a-zA-Z0-9_]*

/*
 * TODO 1 — Add a flex pattern definition for string literals.
 *
 *   A string literal is any sequence of characters except '"'
 *   enclosed in double quotes.  Name the pattern:  string
 *
 *   Add one line here in the definitions section (before %%).
 *   Example form:  name   regex
 */

%%

"while"         { return WHILE; }
"print"         { return PRINT; }

"=="            { return EQ; }
"!="            { return NE; }
"<="            { return LE; }
">="            { return GE; }

{digit}         { yylval.num = atoi(yytext); return NUMBER; }
{id}            { yylval.id  = strdup(yytext); return IDENT; }

%{
/*
 * TODO 2 — Add the scanner rule for {string}.
 *   (a) You must use strdup
 *   (b) Return the token: STRING
 *   Replace this comment block with your rule.
 */
%}

"<"             { return '<'; }
">"             { return '>'; }
"="             { return '='; }
";"             { return ';'; }
"("             { return '('; }
")"             { return ')'; }
"{"             { return '{'; }
"}"             { return '}'; }
"+"             { return '+'; }
"-"             { return '-'; }
"*"             { return '*'; }
"/"             { return '/'; }
"%"             { return '%'; }

[ \t\r\n]+      { /* skip whitespace */ }

.               { fprintf(stdout, "Unknown character: %s\n", yytext); }

%%

int yywrap(void) { return 1; }
