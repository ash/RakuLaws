# Laws behind roast/S04-statement-modifiers/*.t: the programs of the files as they stand there, and the value each gives.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub gives($src, $want) { alike((quietly EVAL $src), $want) }

my @for =
    ('my $a = ""; $a ~= $_ for ("a", "b", "a", "b", "a"); $a', 'ababa'), ('my $a = ""; $a ~= $_ for "a", "b", "a", "b", "a"; $a', 'ababa'), ('my $a = 0; $a += $_ for (1 .. 10); $a', 55), ('my $a = 0; $a += $_ for 1 .. 10; $a', 55), ('my @a = (5, 7, 9); my $a = 3; $a *= $_ for @a; $a', 945),
    ('my @a = (5, 7, 9); my @got; my sub check(Int $n) { @got.push: $n }; check $_ for @a; @got', [5, 7, 9]), ('my $a = ""; $a ~= "<$_>" for "hello"; $a', '<hello>'), ('my $a = ""; my $v = "hello"; $a ~= "<$_>" for $v; $a', '<hello>'), ('my $a = 0; { $a++ } for 1..3; $a', 3), ('my $a = 0; -> $i { $a += $i } for 1..3; $a', 6),
    ('my $i = 0; $_ = 10; $i += $_ for 1..3; ($_, $i)', (10, 6)), ('$_ = 42; my @t; @t.push: $_ for 2, 3; (@t.join(":"), $_)', ('2:3', 42)), ('my $x = 66622 for 1, 2, 3; $x', 66622), ('my $x = 1 for ^3; $x', 1), ('(my @a).push: $_ for ^3; @a.join(",")', '0,1,2'), ('((sub r { "OH HAI" })() for 5).Str', 'OH HAI'),
    ('my @x = <x x x>; $_ = "foo" for @x; @x', ['foo', 'foo', 'foo']), ('my @y = <& a& &b>; s:g/\&/\\\\\&/ for @y; @y', ['\&', 'a\&', '\&b']), ('$_ = "bogus"; my @r = gather { take "{$_}" for <cool but dry> }; @r', ['cool', 'but', 'dry']), ('my $a = ""; try { $a ~= $_ } for <1 2>; $a', '12'), ('my @a; for ^2 -> \c { 1 for first { @a.push(c); 0 }, ^2; }; @a', [0, 0, 1, 1]),
    ('my @a = <a b c>; my %h; %h{.value} //= .key for @a.pairs; %h<a b c>', (0, 1, 2)), ('($_ for $[1,2,3]).elems', 1), ('(1,2, for 3,4).Str', '1 2 1 2'), ('my sub foo { my $s; ($s += $_ for 1..3) }; foo().List', (6, 6, 6)), ('do { my $i = 0; my sub foo($?) { ^2 .map: { $i++ } }; .&foo() for 1; $i }', 2);
law 'for after a statement: the value of each program', @for, -> $src, $want { gives($src, $want) };
law 'two for after one statement are refused', ('1 for <a b> for <c d>;', 'my $x; $x++ for 1 for 2; 1', '1 if 1 if 1', '1 given 1 for 1'), -> $src { throws-a({ EVAL $src }, X::Syntax::Confused) };

# The programs given.t and with.t have in common, WORD being the modifier.
my @topic =
    ('my $a = 0; $a = $_ WORD 2 * 3; $a', 6), ('my $a; $a = $_ WORD 2 * 3; $a', 6), ('my $a = ""; $a = $_ WORD "a"; $a', 'a'), ('my $a = ""; for ^2 { my $b = $_ WORD "a"; $a ~= $b }; $a', 'aa'), ('my $i = 0; $_ = 10; $i += $_ WORD $_ + 3; ($_, $i)', (10, 13)), ('$_ = "bogus"; my @r = gather { take "{$_}" WORD "cool" }; @r', ['cool']),
    ('my $a = "many "; try { $a ~= $_ } WORD "pelmeni"; $a', 'many pelmeni'), ('my @a; for ^2 -> \c { 1 WORD first { @a.push(c); 0 }, ^2; }; @a', [0, 0, 1, 1]), ('(1,2, WORD 3).Str', '1 2');
law 'given and with after a statement: the value of each program', (<given with> X @topic).map(-> ($w, $row) { ($row[0].subst('WORD', $w, :g), $row[1]).item }).List, -> $src, $want { gives($src, $want) };

my @conditions =
    ('my $a = 1; $a = 2 if "a" eq "a"; $a', 2), ('my $a = 1; $a = 3 if "a" eq "b"; $a', 1), ('my $x = 1; my @x = 41, (42 if $x), 43; @x', [41, 42, 43]), ('my $x = 0; my @x = 41, (42 if $x), 43; @x', [41, 43]), ('my $x = 0; my @x = 41, ($x ?? 42 !! slip()), 43; @x', [41, 43]), ('my sub foo() { return () if 1; 123 }; my $ok = 1; for foo() -> @foo { $ok = 0 }; $ok', 1),
    ('my $x = (3 if 1); my $y = (3 if 0); ($x, ?$y)', (3, False)), ('(42 if 0) =:= Empty', True), ('my $a = "oops"; { $a = "ok" } if 1; $a', 'ok'), ('(1,2, if 3).Str', '1 2'), ('my $res; for 1..3 { { $res = $_; last } if $_ == 2 }; $res', 2), ('my $called = False; my module ModuleM { our sub foo() { $called = True } }; ModuleM::foo if True; $called', True),
    ('my $a = 1; $a = 4 unless "a" eq "a"; $a', 1), ('my $a = 1; $a = 5 unless "a" eq "b"; $a', 5), ('my $x = 1; my @x = 41, (42 unless $x), 43; @x', [41, 43]), ('my $x = 0; my @x = 41, (42 unless $x), 43; @x', [41, 42, 43]), ('my $x = 1; my @x = 41, (!$x ?? 42 !! Slip.new()), 43; @x', [41, 43]), ('my $a = "oops"; { $a = "ok" } unless 0; $a', 'ok'), ('(1,2, unless 0).Str', '1 2'), ('my $res; for 1..3 { { $res = $_; last } unless $_ != 2 }; $res', 2);
law 'if and unless after a statement: the value of each program', @conditions, -> $src, $want { gives($src, $want) };
law 'the truth of a literal, of an element, of a value in a hash and of the whole', ((1, True), (0, False), ('true', True), ('', False), ('1', True), ('0', True), (Mu, False), (20, True)), -> $row { my (Mu $v, $want) := $row.list; my Mu @array = 7, $v; my Mu %hash = 0 => 7, 1 => $v; my ($a, $b, $c, $d, $e);
    $a = 1 if $v; $b = 1 if @array[1]; $c = 1 if %hash{1}; $d = 1 if @array; $e = 1 if %hash; ('value' => same(?$a, $want), 'element' => same(?$b, $want), 'in a hash' => same(?$c, $want), 'whole' => ?$d && ?$e) };
law 'and as it is written in the condition', (1,), -> $ { my ($a, $b, $c, $d, $e, $f, $g); $a = 1 if 1; $b = 1 if 0; $c = 1 if "true"; $d = 1 if ""; $e = 1 if "1"; $f = 1 if "0"; $g = 1 if Mu; alike(($a, $b, $c, $d, $e, $f, $g).map({ ?$_ }).List, (True, False, True, False, True, True, False)) };

my @while =
    ('my $a = 0; $a += 1 while $a < 10; $a', 10), ('my $a; $a += 1 while $a < 10; $a', 10), ('my $a = 0; my $b = 0; $a += $b += 1 while $b < 10; $a', 55), ('my @a = "b".."d"; my $a = "a"; $a ~= ", " ~ shift @a while @a; $a', 'a, b, c, d'), ('my @a = "a".."e"; my $a = 0; ++$a while shift(@a) ne "d"; $a', 3), ('my $n = 0; 1,2, while $n++ < 1; $n', 2),
    ('my $a = 0; $a += 1 until $a >= 10; $a', 10), ('my ($a, $b); $a = 0; $b = 0; $a += $b += 1 until $b >= 10; $a', 55), ('my @a = ("a", "b", "a"); my $a = "b"; $a ~= ", " ~ shift @a until !+@a; $a', 'b, a, b, a'), ('my @a = "a".."e"; my $a = 0; $a++ until shift(@a) eq "c"; $a', 2), ('my $n = 0; 1,2, until $n++; $n', 2);
law 'while and until after a statement: the value of each program', @while, -> $src, $want { gives($src, $want) };

my @with =
    ('my $a = 1; $a = 2 with "a" eq "a"; $a', 2), ('my $a = 1; $a = 3 with "a" eq "b"; $a', 3), ('my $a = 1; $a = 3 with Int; $a', 1), |((1, [41, 42, 43]), (0, [41, 42, 43]), ('Nil', [41, 43])).map(-> ($v, $want) { |(("my \$x = $v; my \@x = 41, (42 with \$x), 43; \@x", $want), ("my \$x = $v; my \@x = 41, (\$x andthen 42), 43; \@x", $want)) }),
    ('my $x = Failure.new; my @x; try @x = 41, (42 with $x), 43; $x.so; @x', [41, 43]), ('my $x = Failure.new; my @x; try @x = 41, ($x andthen 42), 43; $x.so; @x', [41, 43]), ('my sub foo() { return () with 1; 123 }; my $ok = 1; for foo() -> @foo { $ok = 0 }; $ok', 1), ('my $x = (3 with 1); my $y = (3 with 0); my $z = (3 with Nil); ($x, $y, ?$z)', (3, 3, False)), ('(42 with Nil) =:= Empty', True),
    ('my $a = "oops"; { $a = "ok" } with 1; $a', 'ok'), ('my $a = "oops"; $a = $_ with 2; $a', 2), ('my $ok = 0; my @a = 1; $ok = 1 with @a; $ok', 1), ('my @x; try (push @x, .abs with 12 div $_) for 0..4; @x', [12, 6, 4, 3]), ('my @x; try push @x, .abs with 12 div $_ for 0..4; @x', [12, 6, 4, 3]), ('my @x; try (push @x, .WHAT.gist without 12 div $_) for 0..4; @x', ['(Failure)']),
    ('my $a = 1; $a = 4 without "a" eq "a"; $a', 1), ('my $a = 1; $a = 5 without Nil; $a', 5), ('my $a = 1; $a = $_ without Int; $a', Int), ('my $x = 1; my @x = 41, (42 without $x), 43; @x', [41, 43]), ('my $x = Failure.new; my @x; try @x = 41, (42 without $x), 43; $x.so; @x', [41, 42, 43]), ('my $a = "oops"; { $a = "ok" } without Nil; $a', 'ok'), ('(1,2, without Nil).Str', '1 2');
law 'with and without after a statement: the value of each program', @with, -> $src, $want { gives($src, $want) };

law 'a block with a placeholder before a modifier is given the value', (69, 100, 'x'), -> $v { my ($a, $b, $c, $d, $e, $f); { $a = $^x } given $v; { $b = $^x } with $v; { $c = $^x } if $v; { $d = $^x } unless 0; { $e = $^x } for $v; { { $f = $^x } without Failure.new; CATCH { default { .defined } } }; $f.so;
    ('given' => same($a, $v), 'with' => same($b, $v), 'if' => same($c, $v), 'unless' => same($d, 0), 'for' => same($e, $v), 'without' => $f.WHAT === Failure) };
law 'and so it is in an EVAL', ('{ $a = $^x } if 100', '{ $a = $^x } given 100', '{ $a = $^x } with 100', '{ $a = $^x } for 100'), -> $src { same(EVAL("my \$a; $src; \$a"), 100) };

done-laws;
