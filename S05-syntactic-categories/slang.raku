# Laws behind roast/S05-syntactic-categories/new-symbols.t: a backslash sequence that the program adds to the language
# of patterns, of one letter or of several.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @new = (('Y', 'YY', 'sym<Y>'), ('Z', 'zed', 'sym<Z>'), ('moep', 'Hax', '<moep>'), ('Qx', 'q+', '<Qx>')).List;
law 'augment slang Regex adds a backslash sequence, which then matches its pattern', @new, -> $name, $rx, $token { alike(EVAL("use MONKEY-TYPING; augment slang Regex \{ token backslash:$token \{ $rx } }; (EVAL(q[?('" ~ $rx.subst('+', 'q') ~ "' ~~ /^\\$name\$/)]), EVAL(q[?('--' ~~ /^\\$name\$/)]))"), (True, False)) };
law 'without it the sequence is an error', @new, -> $name, $rx, $token { throws-a { EVAL "rx/foo \\$name/" } };

done-laws;
