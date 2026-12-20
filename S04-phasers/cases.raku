# Laws behind roast/S04-phasers/*.t: the programs of the files as they stand there, with the trace each must leave.
# Not covered: leave, which Rakudo does not have.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# What a program prints and says on stderr, and its status.
sub ran($src) { my $p = run $*EXECUTABLE, '-e', $src, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); %(:$out, :$err, status => $p.exitcode) }
sub gives($src, $want) { alike((quietly EVAL $src), $want) }

# ---- BEGIN, CHECK, INIT, END ----

my $all = 'my $hist; my $eof; my ($b, $c, $i, $e); my $var; $var = 13;';
my @phasers = 'BEGIN { $hist ~= "begin "; $b = $var }', 'CHECK { $hist ~= "check "; $c = $var }', 'INIT { $hist ~= "init "; $i = $var }', 'ENTER { $hist ~= "enter "; $e = $var }', 'END { print "end $var $eof" }';
law 'a program with one phaser of each kind, written from first to last or from last to first', (@phasers.join('; '), @phasers.reverse.join('; ')), -> $p { my %r = ran("$all $p; " ~ 'print $hist, ($b, $c, $i, $e).map({ .defined ?? "set " !! "unset " }).join; $eof = 29'); same-str(%r<out>, 'begin check init enter unset unset unset unset end 13 29') && same(%r<status>, 0) };
law 'two phasers of each kind in one program, and phasers inside a string', (
    ('my $h; END { print $h }; END { $h ~= "End " }; END { $h ~= "end " }; INIT { $h ~= "I " }; INIT { $h ~= "i " }; CHECK { $h ~= "C " }; CHECK { $h ~= "c " }; BEGIN { $h ~= "B " }; BEGIN { $h ~= "b " }; print "$h|"', 'B b c C I i |B b c C I i end End '),
    ('my $h; END { print $h }; print "<{ END { $h ~= "E" } // "" }>"; print "{ INIT { $h ~= "I"; $h<> } } "; print "{ CHECK { $h ~= "C"; $h<> } } "; print "{ BEGIN { $h ~= "B"; $h<> } } "', '<>BCI BC B BCIE')), -> $src, $want { same-str(ran($src)<out>, $want) };
law 'a program: exit in an END, and an END made by EVAL', (('END exit(5)', '', 5), ('use MONKEY-SEE-NO-EVAL; my $a = 2; EVAL q[my $x = 3; END { $a = $x * $x; print $a }]; print $a, ":"', '2:9', 0), ('END { print "ended" }; exit;', 'ended', 0)), -> $src, $out, $status { my %r = ran($src); same-str(%r<out>, $out) && same(%r<status>, $status) && same-str(%r<err>, '') };
law 'a program that dies: LEAVE and UNDO fire first, and the error is still told', (('sub foo { LEAVE { print "OK" }; die "foobar" }; foo()', 'OK'), ('UNDO { print "undone" }; die "foobar"', 'undone'), ('do { UNDO { print "undone" }; die "foobar" }', 'undone')), -> $src, $out { my %r = ran($src); same-str(%r<out>, $out) && so(%r<err>.contains('foobar')) && %r<status> != 0 };

my @compiled =
    ('my $s; BEGIN { $s ~= "begin1 " }; CHECK { $s ~= "check " }; BEGIN { $s ~= "begin2 " }; $s', 'begin1 begin2 check '), ('my $s; CHECK { $s ~= "check1 " }; BEGIN { $s ~= "begin " }; CHECK { $s ~= "check2 " }; $s', 'begin check2 check1 '),
    ('my $s; my $r = { my $v = CHECK { $s ~= "C" } }; ($r().Str, $r().Str, $s)', ('C', 'C', 'C')), ('my $s; my $r = { my $v = INIT { $s ~= "I" } }; my $before = $s; ($before, $r().Str, $r().Str, $s)', ('I', 'I', 'I', 'I')),
    ('my $s; my $now = $s; BEGIN { $s ~= "begin1 " }; INIT { $s ~= "init " }; BEGIN { $s ~= "begin2 " }; $now', 'begin1 begin2 init '), ('my $s; my $now = $s; CHECK { $s ~= "check1 " }; INIT { $s ~= "init " }; CHECK { $s ~= "check2 " }; $now', 'check2 check1 init '), ('my $s; my $now = $s; INIT { $s ~= "init1 " }; BEGIN { $s ~= "begin " }; INIT { $s ~= "init2 " }; $now', 'begin init1 init2 '),
    ('my $s = "o"; INIT { $s ~= "i" }; $s', 'o'), ('my $s ~= "o"; { INIT { $s ~= "i" } }; $s', 'io'), ('my $v; my @seen; for <first second> { my $sub = { INIT { $v++ } }; @seen.push: $v }; @seen', [1, 1]), ('module InitM { my $foo; INIT $foo = 42; our sub got { $foo } }; InitM::got()', 42), ('class InitC { my $foo; INIT $foo = 42; method got { $foo } }; InitC.got', 42),
    ('(BEGIN { "foo" })', 'foo'), ('(BEGIN "foo")', 'foo'), ('my $u; BEGIN { $u = uc "Cd" }; $u', 'CD'), ('my $u; sub my-uc($x) { $x.uc }; BEGIN { $u = my-uc "Ab" }; $u', 'AB'), ('my $t = ""; try { EVAL q[BEGIN { $t = "begin" }; $t = "run"; 1 1] }; $t', 'begin'), ('enum EnumAtBegin (a => 3); BEGIN for EnumAtBegin.enums { }; 1', 1), ('my %h = END => "a word"; %h<END>', 'a word'),
    ('my $x = BEGIN { 8 }; $x', 8), ('my $x = BEGIN 8; $x', 8), ('my $x = BEGIN { uc "moin" }; $x', 'MOIN'), ('my $x = BEGIN uc "moin"; $x', 'MOIN'), ('my $x = BEGIN { "moin".uc }; $x', 'MOIN'), ('my $x = BEGIN "moin".uc; $x', 'MOIN'),
    ('my $h; my ($iv, $cv, $bv); my $i = { $iv = INIT { "" ~ ($h ~= "I") } }; my $c = { $cv = CHECK { "" ~ ($h ~= "C") } }; my $b = { $bv = BEGIN { "" ~ ($h ~= "B") } }; ($i(), $iv, $i(), $c(), $cv, $c(), $b(), $bv, $b()).map(*.Str).List', ('BCI', 'BCI', 'BCI', 'BC', 'BC', 'BC', 'B', 'B', 'B'));
law 'phasers of compile time in code made by EVAL: the value of each program', @compiled, -> $src, $want { gives($src, $want) };
law 'an END is no value: assigned, it gives nothing true', (1,), -> $ { my $got = try EVAL 'my $end_val = END { 3 }'; !$got };

law 'a closure made by EVAL with a once, a CHECK, a BEGIN: what has fired after the EVAL, after each call, and for a clone', (1,), -> $ { my ($h, $handle); my sub traced($code) { $h = Str; EVAL '$handle = {' ~ $code ~ '}'; my @t = $h; $handle(); @t.push: $h; $handle(); @t.push: $h; $h = ''; my $c = $handle.clone; @t.push: $h; $c(); @t.push: $h; $c(); @t.push: $h; @t.List };
    ('once' => alike(traced('$h ~= "1"; once { $h ~= "F" }; $h ~= "2"'), (Str, '1F2', '1F212', '', '1F2', '1F212')), 'CHECK' => alike(traced('$h ~= "1"; CHECK { $h ~= "C" }; $h ~= "2"; BEGIN { $h ~= "B" }; $h ~= "3"'), ('BC', 'BC123', 'BC123123', '', '123', '123123')), 'BEGIN' => alike(traced('$h ~= "1"; BEGIN { $h ~= "B" }; $h ~= "2"'), ('B', 'B12', 'B1212', '', '12', '1212'))) };
law 'an INIT in a closure made by EVAL has run once by the end of the first call, and does not run for a clone', (1,), -> $ { my ($h, $handle); EVAL '$handle = { $h ~= "r"; INIT { $h ~= "I" }; $h ~= "R" }'; $handle(); my $first = $h; $handle(); my $second = $h; $h = ''; my $clone = $handle.clone; my $cloned = $h; $clone(); same-str($first, 'IrR') && same-str($second, 'IrRrR') && same-str($cloned, '') && same-str($h, 'rR') };
law 'and it has not run when the EVAL is done', (1,), -> $ { my ($h, $handle); EVAL '$handle = { $h ~= "r"; INIT { $h ~= "I" }; $h ~= "R" }'; same($h.defined, False) };

# ---- ENTER, LEAVE, KEEP, UNDO ----

my @blocks =
    ('my $s; my sub foo ($x, $y) { ENTER { $s ~= "(" }; LEAVE { $s ~= ")" }; $s ~= "$x,$y" }; foo(3, 4); my $one = $s; foo(-1, 2); ($one, $s)', ('(3,4)', '(3,4)(-1,2)')), ('my $s; my sub foo ($x, $y) { $s ~= "$x,$y"; LEAVE { $s ~= ")" }; ENTER { $s ~= "(" } }; foo(7, -8); my $one = $s; foo(5, 0); ($one, $s)', ('(7,-8)', '(7,-8)(5,0)')),
    ('my $s; { ENTER { $s ~= "[" }; LEAVE { $s ~= "]" }; $s ~= 21; ENTER { $s ~= "(" }; LEAVE { $s ~= ")" }; ENTER { $s ~= "\x7B" }; LEAVE { $s ~= "\x7D" } }; $s', '[({21})]'), ('my $s; for 1..2 -> $x { $s ~= ","; ENTER { $s ~= "E$x" }; LEAVE { $s ~= "L$x " } }; $s', 'E1,L1 E2,L2 '),
    ('my $s; my sub is_even ($x) { return 1 if $x % 2 == 0; return 0; LEAVE { $s ~= $x } }; my $a = is_even(3); my $t = $s; my $b = is_even(2); ($a, $t, $b, $s)', (0, '3', 1, '32')), ('my sub doit() { if True { LEAVE 1; return "ls" } }; doit()', 'ls'), ('my $left; my sub foo() { do { my IO::Handle $h = $*PROGRAM.open; LEAVE { $left = True; .close with $h }; return 42 } }; (foo(), $left)', (42, True)),
    ('my $s; try { ENTER { $s ~= "(" }; LEAVE { $s ~= ")" }; $s ~= "x"; die "foo" }; $s', '(x)'), ('my $s; try { LEAVE { $s ~= $! // "<undef>" }; die "foo" }; $s', 'foo'), ('my $s; try { $s ~= "("; try { ENTER { die "foo" }; $s ~= "x" }; $s ~= ")" }; $s', '()'), ('my $s; try { $s ~= "("; try { LEAVE { die "foo" }; $s ~= "x" }; $s ~= ")" }; $s', '(x)'),
    ('my $s; try { $s ~= "("; try { ENTER { $s ~= "["; die "foo" }; LEAVE { $s ~= "]" }; $s ~= "x" }; $s ~= ")" }; $s', '([])'), ('my $s; try { ENTER { $s ~= "1"; die "foo" }; ENTER { $s ~= "2" } }; $s', '1'), ('my $s; try { LEAVE { $s ~= "1" }; LEAVE { $s ~= "2"; die "foo" } }; ($s, $!.message)', ('21', 'foo')),
    ('my ($a, $b) = 0, 0; my multi sub m() { $a = 1; LEAVE $b = 2 }; m; ($a, $b)', (1, 2)), ('my $x = 0; for 1..10 { LEAVE { $x++ }; next }; $x', 10), ('my $s = ""; for 1..2 { ENTER { $s ~= $_ for <foo bar> }; $s ~= $_ }; $s', 'foobar1foobar2'), ('my $s = "hello!"; loop { last; LEAVE $s ~= " bye!" }; $s', 'hello! bye!'), ('my $s = "hello!"; for ^3 { next; LEAVE $s ~= " yay!" }; $s', 'hello! yay! yay! yay!'),
    ('my $e = ENTER { 42 }; $e', 42), ('my sub enter-test() { ENTER "SANDMAN" }; enter-test()', 'SANDMAN'), ('my $res; -> { LEAVE $res := now - ENTER now }(); $res.WHAT.^name', 'Duration'), ('my $set; my @v = ^20; my $i = 0; loop { $set ∪= @v[$i++]; last if $i == @v; last if ENTER $set<> }; $set.elems', 2),
    ('my $n; class EnterOnce { method a() { ENTER ++$n } }; EnterOnce.a; $n', 1), ('my int $n; class { method apply { ENTER ++$n } }.apply; $n + 0', 1),
    ('my $s; my sub is_pos ($n) { return (($n > 0) ?? 1 !! Mu); KEEP { $s ~= "$n > 0 " }; UNDO { $s ~= "$n <= 0 " } }; my @r = (1, 0, -1).map({ (?is_pos($_), ~$s) }).eager; @r.List', ((True, '1 > 0 '), (False, '1 > 0 0 <= 0 '), (False, '1 > 0 0 <= 0 -1 <= 0 '))),
    ('my $s; my sub is_pos($n) { return (($n > 0) ?? 1 !! Mu); LEAVE { $s ~= ")" }; KEEP { $s ~= "$n > 0" }; UNDO { $s ~= "$n <= 0" }; LEAVE { $s ~= "(" } }; is_pos(1); my $t = $s; is_pos(-5); ($t, $s)', ('(1 > 0)', '(1 > 0)(-5 <= 0)')), ('my $s; { KEEP { $s ~= "K1 " }; KEEP { $s ~= "K2 " }; UNDO { $s ~= "U1 " }; UNDO { $s ~= "U2 " }; 1 }; $s', 'K2 K1 '), ('my $s; { KEEP { $s ~= "K1 " }; KEEP { $s ~= "K2 " }; UNDO { $s ~= "U1 " }; UNDO { $s ~= "U2 " } }; $s', 'U2 U1 '),
    ('my ($k, $u) = 0, 0; my sub f() { KEEP $k = 1; UNDO $u = 1; fail "foo" }; my $sink = f; $sink.so; ($k, $u)', (0, 1)), ('my $u = 0; try { UNDO $u = 1; die "foobar" }; $u', 1), ('my $u = 0; my sub foo { UNDO $u = 1; fail }; my $f = foo(); $f.so; $u', 1);
law 'the phasers of a block: what each program has gathered', @blocks, -> $src, $want { gives($src, $want) };
law 'two LEAVEs that die give X::PhaserExceptions with both messages, the last one first', (('omg', 'wtf'), ('a', 'b')), -> $x, $y { my sub foo() { LEAVE die $y; LEAVE die $x }; my $e = exception-of({ foo() }); $e.^name eq 'X::PhaserExceptions' && alike($e.exceptions.map(*.message).List, ($x, $y)) };
law '$! in a LEAVE is that of the block, not of a try inside it that is over', (1,), -> $ { my $s; { LEAVE { $s ~= (defined($!) ?? 'yes' !! 'no') }; try { die 'foo' }; $s ~= (defined($!) ?? 'aye' !! 'nay') }; same-str($s, 'ayeno') };

# ---- FIRST, NEXT, LAST ----

my @loops =
    ('my $s = ""; for 1..2 { FIRST { $s ~= $_ } }; $s', '1'), ('my ($a, $in); for 1..2 { $a++; FIRST { $in = $a } }; $in.defined', False), ('my $s = ""; for 1..2 { FIRST { $s ~= $_ }; FIRST { $s ~= ":" }; FIRST { $s ~= " " } }; $s', '1: '), ('my $s = ""; for 1..2 { FIRST { $s ~= "f1" }; ENTER { $s ~= "e" }; FIRST { $s ~= "f2" } }; $s', 'f1f2ee'), ('my $i = 0; my $s = ""; while $i < 3 { FIRST { $s ~= "Here" }; $s ~= $i++ }; $s', 'Here012'),
    ('my $s = ""; for 10..1 -> $i { LAST { $s ~= "no" } }; $s', ''), ('my $s; my $i = 0; while $i < 6 { LEAVE { last }; $i++; $s ~= $i }; $s', '1'), ('my $s = ""; my $i = 0; while $i < 3 { LEAVE { $s ~= "leaving" }; $i++; $s ~= $i }; $s', '1leaving2leaving3leaving'), ('my $s; for 1 { last; ENTER { $s = "hurz" } }; $s', 'hurz'),
    ('my sub a() { for 1, 2 { LAST return $_ } }; a()', 2), ('my sub b() { for 1, 2 -> $x { LAST { return $x } } }; b()', 2),
    ('my (@f, @n, @l); my sub foo($a) { for ^$a { FIRST @f.push($a); NEXT @n.push($a); LAST @l.push($a); foo($a - 1) } }; foo(3); (@f.join, @n.join, @l.join)', ('3211211211', '121231212312123', '1121121123')),
    ('my $s = ""; for 1..5 { NEXT { $s ~= ":" }; next if $_ % 2 == 1; $s ~= $_ }; $s', ':2::4::'), ('my $s = ""; for 1..5 { next if $_ % 2 == 1; $s ~= $_; NEXT { $s ~= ":" } }; $s', ':2::4::'), ('my $s = ""; for 1..5 { next if $_ % 2 == 1; NEXT { $s ~= ":" }; $s ~= $_ }; $s', ':2::4::'), ('my $s = ""; for 1..2 { NEXT { $s ~= "n" }; LAST { $s ~= "l" } }; $s', 'nnl'),
    ('my $s = ""; try { for 1..5 { NEXT { $s ~= $_ }; die if $_ > 3 }; 0 }; $s', '123'), ('my $s = ""; for 1..5 { NEXT { $s ~= $_ }; last if $_ > 3 }; $s', '123'), ('my $s = ""; my $n = 0; my $i; while $n < 5 { NEXT { ++$n }; NEXT { $s ~= $n }; last if $i++ > 100 }; $s', '01234'), ('my $s = ""; loop (my $n = 0; $n < 5; ++$n) { NEXT { $s ~= $n } }; $s', '01234'), ('my $s = ""; my @x = 0..4; for @x { NEXT { $s ~= $_ } }; $s', '01234');
law 'the phasers of a loop: what each program has gathered', @loops, -> $src, $want { gives($src, $want) };
law 'a FIRST that is only a value warns of nothing', (1,), -> $ { my %r = ran('loop { FIRST "Here"; last }; print "done"'); same-str(%r<out>, 'done') && same-str(%r<err>, '') };

# ---- PRE, POST ----

my $subs = 'my sub foo(Int $i) { PRE { $i < 5 }; return 4 }; my sub bar(Int $i) { return 4; POST { $i < 5 } }; my sub baz(Int $i) { PRE { $i > 0 }; PRE { $i < 23 }; return 5 }; my sub qox(Int $i) { return 6; POST { $i > 0 }; POST { $i < 42 } }; my class Another { method test(Int $x) { return 3 * $x; POST { $_ > 4 } } }; my $pt = Another.new; ';
law 'subs and a method with PRE and POST: the value of a call they allow', (('foo(2)', 4), ('bar(3)', 4), ('baz(2)', 5), ('qox(23)', 6), ('$pt.test(2)', 6)), -> $call, $want { gives($subs ~ $call, $want) };
law 'and the exception of one they do not, which names the phaser', (('foo(10)', 'PRE'), ('bar(10)', 'POST'), ('baz(-1)', 'PRE'), ('baz(42)', 'PRE'), ('qox(-1)', 'POST'), ('qox(123)', 'POST'), ('$pt.test(1)', 'POST')), -> $call, $phaser { my $e = exception-of({ EVAL $subs ~ $call }); $e.^name eq 'X::Phaser::PrePost' && same-str($e.phaser, $phaser) };
my @asserts =
    ('my $s; { PRE { $s ~= "("; 1 }; POST { $s ~= ")"; 1 }; $s ~= "x" }; $s', '(x)'), ('my $s; { POST { $s ~= ")"; 1 }; LEAVE { $s ~= "]" }; ENTER { $s ~= "[" }; PRE { $s ~= "("; 1 }; $s ~= "x" }; $s', '([x])'), ('my $s; try { { PRE { $s ~= "("; 0 }; PRE { $s ~= "*"; 1 }; ENTER { $s ~= "[" }; $s ~= "x"; LEAVE { $s ~= "]" }; POST { $s ~= ")"; 1 } } }; $s', '('),
    ('my $s; try { { POST { $s ~= "z"; 1 }; POST { $s ~= "x"; 0 }; LEAVE { $s ~= "y" } } }; $s', 'yx'), ('my $s; try { POST { $s ~= $! // "<undef>"; 1 }; die "foo" }; $s', 'foo');
law 'PRE and POST among the other phasers: what each program has gathered', @asserts, -> $src, $want { gives($src, $want) };
law 'POST sees no $! when the block ends well, although a try in it has failed', ('foo', 'x'), -> $w { my $str = ''; try { POST { $str ~= (defined $!) ?? 'yes' !! 'no'; 1 }; try { die $w }; $str ~= (defined $!) ?? 'aye' !! 'nay' }; same-str($str, 'ayeno') };
law 'a POST that fails after a die does not take the place of the exception', ('foo', 'x'), -> $w { try { POST { 0 }; die $w }; same-str(($! // '').Str, $w) };

done-laws;
