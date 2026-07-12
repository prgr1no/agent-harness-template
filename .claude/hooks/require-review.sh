#!/bin/sh
# Claude Code adapter for the canonical review gate. Wired with matcher "Bash"
# (Claude Code matchers match tool NAMES only). Fires ONLY when the command
# actually invokes a git push. Detection pipeline:
#   1. Heredoc bodies are stripped before tokenizing (they are prose, not
#      commands — otherwise documentation that mentions a push would trigger
#      the gate); scanning resumes after each terminator line.
#   2. shlex with punctuation_chars tokenizes the rest; metacharacters
#      ( ; & | < > ( ) and NEWLINES ) are their own tokens even when glued,
#      comments are disabled so # cannot swallow a newline, and quoted text
#      (commit messages, echo strings — even multiline) never triggers.
#   3. A push is recognized in command position only (start or after a
#      metacharacter token), skipping git global options and env prefixes.
# Fail-open on unparseable input: this layer is local discipline; the git
# pre-push hook and CI are the backstop.
# NOTE: the hook JSON arrives on stdin and must be captured BEFORE piping into
# python (a heredoc program would consume stdin and always see empty input).
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
INPUT="$(cat)"
IS_PUSH=$(printf '%s' "$INPUT" | python3 -c '
import json, re, shlex, sys

HEREDOC_OPEN = re.compile(r"(?<!<)<<(?!<)(-?)\s*([\"\x27]?)(\w+)\2")
METACHARS = ";()<>|&\n"

def strip_heredocs(cmd):
    """Drop heredoc body lines (prose, not commands); keep everything else."""
    out, pending = [], []
    for line in cmd.split("\n"):
        if pending:
            delim, dash = pending[0]
            if (line.lstrip("\t") if dash else line) == delim:
                pending.pop(0)
            continue
        out.append(line)
        for m in HEREDOC_OPEN.finditer(line):
            pending.append((m.group(3), m.group(1) == "-"))
    return "\n".join(out)

try:
    cmd = json.load(sys.stdin).get("tool_input", {}).get("command", "")
    lex = shlex.shlex(strip_heredocs(cmd), posix=True, punctuation_chars=METACHARS)
    lex.whitespace = " \t\r"      # newline is a command boundary, not whitespace
    lex.whitespace_split = True
    lex.commenters = ""           # a # comment must not swallow the newline
    toks = list(lex)
except (ValueError, json.JSONDecodeError):
    print("no"); sys.exit(0)

def is_sep(t):
    return bool(t) and all(c in METACHARS for c in t)

start = True
i = 0
while i < len(toks):
    t = toks[i]
    if is_sep(t):
        start = True; i += 1; continue
    if start and not t.startswith("-") and "=" in t and "/" not in t.split("=")[0]:
        i += 1; continue          # env-var prefix (FOO=bar cmd)
    if start and t == "git":
        j = i + 1                 # skip git global options to the subcommand
        while j < len(toks):
            if toks[j] in ("-C", "-c"):
                j += 2
            elif toks[j].startswith("-"):
                j += 1
            else:
                break
        if j < len(toks) and toks[j] == "push":
            print("yes"); sys.exit(0)
    start = False
    i += 1
print("no")
')
if [ "$IS_PUSH" = "yes" ]; then
  exec "$ROOT/scripts/require-review.sh"
fi
exit 0
