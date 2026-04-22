# CS F363 – Assignment 3  |  Makefile (student build)
# -------------------------------------------------------
# Usage:
#   make          – build the compiler from template/
#   make test     – smoke-test against all 10 graded tests
#   make practice – run the two practice tests
#   make clean    – remove generated files

CC     = gcc
CFLAGS = -g -Wall
LEX    = flex
YACC   = bison
YFLAGS = -dy

TARGET = compiler
SRC    = ../template
SRCS   = lex.yy.c y.tab.c driver.c
TC     = ../testcases

# Positive: compile succeeds; compare lli stdout with output/testNN.txt
# test01: GCD via Euclidean algorithm (%) + type override: result → str label
# test02: Fibonacci sequence (first 10 terms)
# test03: Digit extraction (% and /) + type override: count → str
# test04: LCM via GCD + 2^10 exponentiation
# test05: Nested while sums + type override: grand_total → str
POSITIVE = test01 test02 test03 test04 test05

# Compile-error: compiler must exit non-zero; stdout must contain expected line
# test06: % applied to string operand (type error)
# test07: undeclared variable in complex expression
# test09: type override to str, then arithmetic on that str (a='sum'; a*b)
# test10: syntax error — missing closing brace in nested while
COMPILE_ERR = test06 test07 test09 test10

# Runtime-error: compile succeeds; lli combined output must contain expected
# test08: type override inside loop body — LLVM dominance violation
# test11: modulo by zero (divisor computed at runtime)
RUNTIME_ERR = test08 test11

PRACTICE = practice01 practice02

.PHONY: all clean test practice

# ── Build ──────────────────────────────────────────────
all: $(TARGET)

$(TARGET): lex.yy.c y.tab.c y.tab.h driver.c
	$(CC) $(CFLAGS) $(SRCS) -o $(TARGET)

lex.yy.c: $(SRC)/lex.l y.tab.h
	cp $(SRC)/lex.l .
	$(LEX) lex.l

y.tab.c y.tab.h: $(SRC)/yacc.y
	cp $(SRC)/yacc.y .
	cp $(SRC)/driver.c .
	$(YACC) $(YFLAGS) yacc.y

# ── Smoke test (all 10 graded tests) ───────────────────
test: $(TARGET)
	@PASS=0; FAIL=0; TOTAL=0; \
	echo ""; \
	echo "=== CS F363 Assignment 3 – Smoke Test ==="; \
	echo ""; \
	echo "--- Positive tests ---"; \
	for t in $(POSITIVE); do \
	    TOTAL=$$((TOTAL+1)); \
	    ./$(TARGET) $(TC)/input/$$t.txt /tmp/a3_$$t.ll > /tmp/a3_$$t.cout 2>&1; \
	    if [ $$? -ne 0 ]; then \
	        printf "  FAIL [%s] compiler failed\n" "$$t"; \
	        sed 's/^/         /' /tmp/a3_$$t.cout; \
	        FAIL=$$((FAIL+1)); continue; \
	    fi; \
	    got=$$(lli /tmp/a3_$$t.ll 2>/dev/null | tr -d '\r'); \
	    want=$$(tr -d '\r' < $(TC)/output/$$t.txt); \
	    if [ "$$got" = "$$want" ]; then \
	        printf "  PASS [%s]\n" "$$t"; PASS=$$((PASS+1)); \
	    else \
	        printf "  FAIL [%s] output mismatch\n" "$$t"; \
	        printf "         expected: %s\n" "$$(echo "$$want" | head -1)"; \
	        printf "         got:      %s\n" "$$(echo "$$got"  | head -1)"; \
	        FAIL=$$((FAIL+1)); \
	    fi; \
	done; \
	echo ""; \
	echo "--- Compile-error tests ---"; \
	for t in $(COMPILE_ERR); do \
	    TOTAL=$$((TOTAL+1)); \
	    got=$$(./$(TARGET) $(TC)/input/$$t.txt /tmp/a3_$$t.ll 2>&1); \
	    rc=$$?; \
	    want=$$(head -1 $(TC)/output/$$t.txt | tr -d '\r'); \
	    if [ $$rc -eq 0 ]; then \
	        printf "  FAIL [%s] compiler should exit non-zero\n" "$$t"; \
	        FAIL=$$((FAIL+1)); continue; \
	    fi; \
	    if echo "$$got" | grep -qF "$$want"; then \
	        printf "  PASS [%s]\n" "$$t"; PASS=$$((PASS+1)); \
	    else \
	        printf "  FAIL [%s] wrong error message\n" "$$t"; \
	        printf "         expected (contains): %s\n" "$$want"; \
	        printf "         got:                 %s\n" "$$(echo "$$got" | head -1)"; \
	        FAIL=$$((FAIL+1)); \
	    fi; \
	done; \
	echo ""; \
	echo "--- Runtime-error tests ---"; \
	for t in $(RUNTIME_ERR); do \
	    TOTAL=$$((TOTAL+1)); \
	    ./$(TARGET) $(TC)/input/$$t.txt /tmp/a3_$$t.ll > /dev/null 2>&1; \
	    if [ $$? -ne 0 ]; then \
	        printf "  FAIL [%s] compiler failed unexpectedly\n" "$$t"; \
	        FAIL=$$((FAIL+1)); continue; \
	    fi; \
	    got=$$(lli /tmp/a3_$$t.ll 2>&1); \
	    want=$$(head -1 $(TC)/output/$$t.txt | tr -d '\r'); \
	    if echo "$$got" | grep -qF "$$want"; then \
	        printf "  PASS [%s]\n" "$$t"; PASS=$$((PASS+1)); \
	    else \
	        printf "  FAIL [%s] wrong runtime output\n" "$$t"; \
	        printf "         expected (contains): %s\n" "$$want"; \
	        printf "         got: %s\n" "$$(echo $$got | head -c 80)"; \
	        FAIL=$$((FAIL+1)); \
	    fi; \
	done; \
	echo ""; \
	printf "Results: %d / %d passed\n" "$$PASS" "$$TOTAL"; \
	echo ""

# ── Practice tests (ungraded) ──────────────────────────
practice: $(TARGET)
	@PASS=0; FAIL=0; \
	echo ""; \
	echo "=== Practice Tests (ungraded) ==="; \
	echo ""; \
	for t in $(PRACTICE); do \
	    ./$(TARGET) $(TC)/input/$$t.txt /tmp/a3_$$t.ll > /dev/null 2>&1; \
	    if [ $$? -ne 0 ]; then \
	        printf "  FAIL [%s] compiler error\n" "$$t"; \
	        FAIL=$$((FAIL+1)); continue; \
	    fi; \
	    got=$$(lli /tmp/a3_$$t.ll 2>/dev/null | tr -d '\r'); \
	    want=$$(tr -d '\r' < $(TC)/output/$$t.txt); \
	    if [ "$$got" = "$$want" ]; then \
	        printf "  PASS [%s]\n" "$$t"; PASS=$$((PASS+1)); \
	    else \
	        printf "  FAIL [%s]\n" "$$t"; \
	        printf "         expected: %s\n" "$$(echo "$$want" | head -1)"; \
	        printf "         got:      %s\n" "$$(echo "$$got"  | head -1)"; \
	        FAIL=$$((FAIL+1)); \
	    fi; \
	done; \
	echo ""; \
	printf "Practice: %d / %d passed\n" "$$PASS" "$$((PASS+FAIL))"; \
	echo ""

clean:
	rm -f lex.yy.c y.tab.c y.tab.h yacc.y lex.l driver.c \
	      $(TARGET) /tmp/a3_*.ll /tmp/a3_*.cout
