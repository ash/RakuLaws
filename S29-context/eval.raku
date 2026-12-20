# Laws behind roast/S29-context/eval.t and evalfile.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Expressions as text with their value worked out here.
sub expression($depth) {
    if !$depth || rnd(4) == 0 { my $n = rnd(40) - 10; return ($n < 0 ?? "($n)" !! ~$n, $n) }
    my ($a, $x) = expression($depth - 1); my ($b, $y) = expression($depth - 1);
    given rnd(5) {
        when 0  { ("($a + $b)", $x + $y) }
        when 1  { ("($a - $b)", $x - $y) }
        when 2  { ("($a * $b)", $x * $y) }
        when 3  { ("($a max $b)", $x max $y) }
        default { ("($a < $b ?? $a !! $b)", $x < $y ?? $x !! $y) }
    }
}
my @expressions = (^45).map({ expression(4).List }).List;
my @ints = ints(:n(40)).tail(60).List;

law 'EVAL of an expression is its value',          @expressions, -> $t, $v { ('sub' => same(EVAL($t), $v), 'method' => same($t.EVAL, $v)) };
law 'EVAL of what .raku writes is the value again', (flat @ints, rats(:n(8)), strings(:n(15))), -> $v { alike(EVAL($v.raku), $v) };
law 'EVAL of several statements is the last of them', pairs-of(@expressions, @expressions, :n(30)), -> $a, $b { same(EVAL("my \$w = $a[0]; my \$x = $b[0]; \$x"), $b[1]) };
law 'a value that is not a string is EVALed as its string', @ints, -> $n { same(EVAL($n), $n) && same($n.EVAL, $n) };
law 'a Blob is EVALed as the text it encodes',     strings(:n(25)), -> $s { same-str(EVAL($s.raku.encode('utf8')), $s) };

# Scopes.
law 'EVAL sees the variables around it and can change them', pairs-of(@ints, @ints, :n(30)), -> $a, $b { my $x = $a; my @l = $a, $b; my $seen = EVAL('$x + @l[1]'); EVAL('$x = @l[1]; @l.push(7)');
    ('seen' => equal($seen, $a + $b), '$x' => equal($x, $b), '@l' => equal(@l.elems, 3)) };
law 'also a sigilless one, a native one and a sub', (-8 .. 8), -> $n { my \s = $n; my int $i = $n; my sub twice($k) { $k * 2 }; equal(EVAL('s + $i'), 2 * $n) && equal(EVAL('twice(s)'), 2 * $n) };
law 'it sees those of the place where it is written, not where it is called from', (1 .. 8), -> $n { my $a = -1; my sub closure { my $a = $n; sub ($s) { EVAL $s } }; equal(closure()('$a'), $n) };
class K { has $.v; method e($s) { EVAL $s } }
law 'EVAL in a method sees self',                  (1 .. 8), -> $n { my $k = K.new(v => $n); equal($k.e('self.v + 1'), $n + 1) && $k.e('self') === $k };
law 'and the private names of the attributes',     (1 .. 10), -> $n { my $k = K.new(v => $n); equal($k.e('$!v'), $n) };
law 'what EVAL declares is gone after it',         (1 .. 8), -> $n { my $x = 5; EVAL("my \$x = $n; my \$y$n = 1; sub inner$n \{ }"); equal($x, 5) && throws-a({ EVAL("\$y$n") }) && throws-a({ EVAL("inner{$n}()") }) };
law 'a closure made by EVAL keeps working',        (1 .. 8), -> $n { my &f = EVAL("my \$c = $n; sub \{ \$c++ }"); f(); f(); equal(f(), $n + 2) };
law 'one text can be EVALed again and again',      (0 .. 10), -> $n { my $x = 0; EVAL '$x++' for ^$n; equal($x, $n) };
law 'EVAL in EVAL',                                (1 .. 5), -> $depth { my $t = '42'; $t = "EVAL({$t.raku})" for ^$depth; equal(EVAL($t), 42) };

# Errors.
law 'a syntax error is thrown as an X::Comp, and nothing of the text has run', ('$ran = 1; 1 1)', '$ran = 1; 5 +', '$ran = 1; $nosuch', '$ran = 1; nosuch()', '$ran = 1; {'), -> $t { my $ran = 0; my $e = exception-of({ EVAL $t }); ('thrown' => $e.defined && ($e ~~ X::Comp || $e ~~ X::Comp::Group), 'not run' => equal($ran, 0)) };
law 'EVAL does not catch what the text throws',    strings(:n(20)).grep(*.chars).List, -> $s { my $e = exception-of({ EVAL "die {$s.raku}; 1" }); $e ~~ X::AdHoc && same-str($e.message, $s) };
law 'a missing module is an error',                ('use No::Such::Module; 1', 'need No::Such; 1'), -> $t { throws-a({ EVAL $t }) };
law 'an unknown language is an error that names it', <nosuch rt112472 Klingon>, -> $l { my $e = exception-of({ EVAL('1', :lang($l)) }); $e ~~ X::Eval::NoSuchLang && $e.message.contains($l) };
law 'a block is not something to EVAL',            [1], -> $ { throws-a({ my $b = { 42 }; EVAL $b }) };
law 'with :check the text is compiled and not run', (1 .. 10), -> $n { my ($begin, $check, $run) = 0 xx 3; EVAL("BEGIN \$begin = $n; CHECK \$check = $n; \$run = $n", :check); ('BEGIN' => equal($begin, $n), 'CHECK' => equal($check, $n), 'body' => equal($run, 0)) };

# EVALFILE
my $dir = $*TMPDIR.add("laws-eval-$*PID"); $dir.mkdir;
sub in-file($t, &f) { my $file = $dir.add('some file.raku'); $file.spurt($t); LEAVE $file.unlink; f($file) }
law 'EVALFILE of a file is EVAL of its text, given a path or a string', @expressions.head(25), -> $t, $v { in-file($t, -> $f { same(EVALFILE($f), $v) && same(EVALFILE($f.Str), $v) }) };
law 'EVALFILE sees the variables around it',       (1 .. 10), -> $n { my $outer = $n; my $got; my $file = $dir.add('v.raku'); $file.spurt('$outer * 2'); $got = EVALFILE($file); $file.unlink; equal($got, $n * 2) };
law '$?FILE and a backtrace name the file',        ('$?FILE', 'Backtrace.new.list.map(*.file).join(" ")'), -> $t { in-file($t, -> $f { EVALFILE($f).contains('some file.raku') }) };
law 'EVALFILE of no file is an error',             <nowhere no/where>, -> $n { throws-a({ EVALFILE($dir.add($n)) }) };

law 'the file in a backtrace is named exactly as it was given', ('plain.raku', 'with space.raku', 'é.raku'), -> $n { my $file = $dir.add($n); $file.spurt("\n\nBacktrace.new"); my $abs = EVALFILE($file.Str).list.map(*.file).grep($file.Str).elems; my $rel = indir($dir, { EVALFILE($n).list.map(*.file).grep($n).elems }); $file.unlink; ('whole path' => $abs > 0, 'relative' => $rel > 0) };

$dir.rmdir;

# More of the scopes.
my $top = 5; my @top = 1, 2; my constant TOP = 11;
class Reader { method e($s) { EVAL $s } }
law 'EVAL in a method of a class or of an instance sees the variables around the class', ('$top' => 5, '1 + $top' => 6, '@top[1]' => 2, 'TOP' => 11, '$s.chars' => 8), -> $p { ('class' => equal(Reader.e($p.key), $p.value), 'instance' => equal(Reader.new.e($p.key), $p.value)) };
law 'the method EVAL sees the variables around it',  @ints.head(20).List, -> $n { my $x = $n; my @l = $n, 1; my \s = $n; my int $i = 3; ('$' => equal('$x'.EVAL, $n), '@' => equal('@l[0] + @l[1]'.EVAL, $n + 1), 'sigilless' => equal('s'.EVAL, $n), 'native' => equal('$i'.EVAL, 3), 'changed' => do { '$x = 7'.EVAL; equal($x, 7) }) };
law 'EVAL of a text with nothing in it gives nothing, and natives around it stay', ('', ' ', "\n\n", '# a comment', ';'), -> $t { my int $a = 4; my num $b = 2e0; my str $c = 'c'; my $lives = False; my $v; try { $v = EVAL($t); $lives = True }; ('lives' => $lives, 'value' => !$v.defined, 'around' => $a == 4 && $b == 2e0 && $c eq 'c') };
law 'what is EVALed has the language version of the program', <c d>, -> $v { my $p = run $*EXECUTABLE, '-e', "use v6.$v; use MONKEY-SEE-NO-EVAL; EVAL 'print \$*RAKU.version'", :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ('version' => same-str($out, "6.$v"), 'errors' => same-str($err, ''), 'exit' => equal($p.exitcode, 0)) };

law 'what ends a text with an error comes out of EVAL', ('die; 1', 'die "x"; 1', 'die 5; 1', 'X::AdHoc.new.throw; 1', 'fail "x"', 'my Int $i = "a"; 1'), -> $t { throws-a({ my $r = EVAL $t; $r.sink if $r ~~ Failure; 1 }) };

# Roast's own texts and values. A table.
law 'EVAL and EVALFILE of Roast\'s texts, sub and method', [1], -> $ { $dir.mkdir; LEAVE $dir.rmdir; my $foo = 1234; my $some = 'samovar'; my $number = 2; my $bytes = "'møp'".encode('UTF-8'); my $file = $dir.add('roast.raku');
    my &filed = -> $t { $file.spurt($t); LEAVE $file.unlink; (EVALFILE($file), EVALFILE($file.Str)) };
    ('5' => EVAL('5') === 5 && '5'.EVAL === 5, 'a variable' => EVAL('$foo') === 1234, '88' => EVAL(88) === 88 && 88.EVAL === 88, 'a number in one' => EVAL($number) === 2 && $number.EVAL === 2, 'a Blob' => same-str(EVAL($bytes), 'møp') && same-str(EVAL('"I ® U"'.encode), 'I ® U'),
     'a file' => alike(filed("32 + 10\n"), (42, 42)), 'a file with a variable' => alike(filed("\$some\n"), ('samovar', 'samovar')), 'in a class' => Reader.e('5') === 5 && Reader.new.e('5') === 5) };

done-laws;
