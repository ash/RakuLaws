# Laws behind roast/S02-names-vars/names.t, varnames.t, variables-and-packages.t, contextual.t, signature.t, fmt.t, perl.t and
# list_array_perl.t: names that meet other names, variables used before their declaration runs, the special variables declared
# again, .raku of less usual values, and structures that hold themselves.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }
my @ints  = ints(:n(40)).grep(*.abs < 2 ** 60).List;
my @two   = pairs-of(@ints, @ints, :n(50));
my @words = words-domain(:n(40));
my $serial = 0;

# ---- declared later ----
# A sub and the variable it uses, the sub called $n times before the declaration is run.
law 'a sub sees a variable declared after it: undefined until its declaration runs, then counting on', (1 .. 6).list, -> $n {
    ('declared after the calls' => do { my @r = (^$n).map({ later() }); my $v; sub later { $v++ }; @r eqv [^$n] }, 'with a value not yet given' => do { my @r = (^$n).map({ valued() }); my $v = 30; sub valued { $v++ }; @r eqv [^$n] && $v == 30 },
     'given in BEGIN' => do { my @r = (^$n).map({ begun() }); my $v; BEGIN { $v = 3 }; sub begun { $v++ }; $n > 0 && @r == $n && @r eqv [@r[0] X+ ^$n] }) };
law 'set in a BEGIN block, its first value is the one from there', [1], -> $ { EVAL('my @r = baz(), baz(), baz(); my $a; BEGIN { $a = 3 }; sub baz { $a++ }; @r') eqv [3, 4, 5] };
law 'an our sub keeps a lexical of the block it came from', pairs-of(@ints, (1 .. 6).list, :n(20)), -> $x, $n { my $f = 'grtz-' ~ ('a' .. 'z').list[$serial++ % 26] ~ ('a' .. 'z').list[$serial div 26]; EVAL("\{ my \$a = $x; our sub $f \{ \$a++ \} \}; my \@r = (^$n).map(\{ \&OUR::{$f}() \}); \@r") eqv [$x X+ ^$n] };
law 'changes in the sub and outside it are to one variable', (1 .. 10).list, -> $n { my $a; my sub bump { $a++ }; my @r; for ^$n { @r.push: bump; $a++ }; @r eqv [(^$n).map(* * 2)] };
law 'a block that used an outer variable may not declare one of that name, in any form', ('my $i = 1', 'my ($i) = 1', 'my ($j, $i) = 1, 2', 'my Int $i', 'our $i = 1').List, -> $d { throws-a({ EVAL "sub s(\$i is copy) \{ my \@a; for 1..3 \{ \@a.push(\$i); $d; \} \}; s(9)" }, X::Redeclaration::Outer) };
law '$OUTER::_ is the topic around the block',           @words, -> $w { my $t; for $w { $t = sub { $OUTER::_ } }; my $deep; for $w { $deep = sub { my $x = 1; { $OUTER::OUTER::_ } } }; my $b; for $w { for 'in' { $b = $OUTER::_ } }; $t() eq $w && $b eq $w };

# ---- dynamic variables ----
law 'a routine may be a dynamic variable',               @two, -> $x, $y { my sub call { &*CC($y) }; my &*CC = -> $v { $x + $v }; my sub other { my &*CC = { $_ * 2 }; call() }; call() === $x + $y && other() === $y * 2 && call() === $x + $y };
law 'our with the * twigil makes a dynamic variable that callees see', @two, -> $x, $y { EVAL("sub f \{ (\$*lawsvar, \%*lawshash<k>, \@*lawslist.join(',')) \}; our \$*lawsvar = $x; our \%*lawshash = k => $y; our \@*lawslist = $x, $y; f()") eqv ($x, $y, "$x,$y") };
module Elsewhere { our sub run() { @*SEEN }; our sub add($x) { @*SEEN.push: $x }; our sub deep() { (&run() , %*MAP<a>) } }
law 'a sub in another package sees the dynamic variables of its caller', (|(((1, 2, 3), 42),), |pairs-of(int-lists(:n(20)), @ints, :n(30))).List, -> $l, $x { my @*SEEN = $l.list; my %*MAP = a => $x; Elsewhere::add($x); Elsewhere::run() eqv [|$l, $x] && Elsewhere::deep()[1] === $x };

# ---- .fmt without a format ----
law 'a pair formats as key, tab, value; a hash as such a line for each', (|(('1', 'a'),), |pairs-of(@words, (|@ints.head(10), 'a', 1.5, True).List, :n(40))).List, -> $k, $v { my %h = $k => $v, zzz => 1; str-is(($k => $v).fmt, "$k\t$v") && str-is(($k => $v).fmt(), "$k\t$v") && str-is({ $k => $v }.fmt(), "$k\t$v") && str-is(%h.fmt.lines.sort.join('|'), ("$k\t$v", "zzz\t1").sort.join('|')) && str-is(Map.new(($k => $v)).fmt, "$k\t$v") };

# ---- names that meet ----
law 'a term or a sub named like a quoting operator is that term or sub', <s m q y tr rx qq Q qw>, -> $n { ('term' => EVAL("my \\$n = 42; $n + 1") == 43, 'sub' => EVAL("sub $n \{ 42 \}; $n, 1").List eqv (42, 1), 'call' => EVAL("sub $n\(\$x) \{ \$x + 1 \}; {$n}(4)") == 5) };
law 'a sub of a package may have a name with underscores and digits', <_b __ _1x a_b x2>, -> $n { my $m = 'LawsUnder' ~ $serial++; EVAL("module $m \{ our sub $n\(\$x = 'none') \{ \"$n \$x\" \} \}; {$m}::{$n}() ~ '|' ~ {$m}::{$n}(3)") eq "$n none|$n 3" };
law 'a class may have a name that begins like an operator, or is the word for something', <Quox Q1 Qx Class Sub2 My Method-x Role If Xor Zip>, -> $n { EVAL("my class $n \{ has \$.x; method v \{ \$!x + 1 \} \}; my \$o = {$n}.new(x => 4); (\$o.v, \$o ~~ $n, $n.^name)") eqv (5, True, $n) };
law 'a class of a package is declared once, however many EVALs do it', (1 .. 4).list, -> $k { my $c = 'LawsTwice' ~ $serial++; EVAL("class $c \{ has \$.a \}"); throws-a({ EVAL "class $c \{ has \$.a \}" }, X::Redeclaration) && EVAL("my class Own$k \{ method v \{ $k \} \}; Own$k.v") == $k && EVAL("my class Own$k \{ method v \{ $k + 1 \} \}; Own$k.v") == $k + 1 };
law 'an enum and a sub of one name: the name with an argument is the enum, & is the sub', (0, 1, 2).List, -> $i { my module A { enum Day is export <Mon Tue Wed>; sub Day is export { 'sub Day' } }; import A; my $want = (Mon, Tue, Wed)[$i]; ('coercer' => Day($i) === $want, 'sub' => &Day() eq 'sub Day', 'bare' => Day.^name.ends-with('Day') && $want ~~ Day) };
law 'a module and a sub of one name: bare is the module, & the sub', <foo bar baz-x>, -> $n { EVAL("my module $n \{ \}; sub $n\() \{ 'OH $n' \}; ({$n}.HOW.^name.ends-with('ModuleHOW'), \&{$n}(), {$n}().HOW.^name.ends-with('CoercionHOW'))") eqv (True, "OH $n", True) };
law ':: is a PseudoStash',                               [1], -> $ { ::.WHAT === PseudoStash && ::.^methods.map(*.name).sort.List eqv PseudoStash.^methods.map(*.name).sort.List && MY::.WHAT === PseudoStash };

# The short name by the names of the parts: what is left of each after its last ::.
role Foo[\T] { }
role Foo::Bar[\T] { }
role Foo::Bar::Baz[\T1, \T2] { }
sub tree($depth) { my $k = $depth <= 0 ?? 0 !! rnd(4); $k == 0 ?? one-of(((Int, 'Int'), (Str, 'Str'), (IO::Path, 'Path'))) !! $k == 1 ?? do { my $a = tree($depth - 1); (Foo[$a[0]], "Foo[$a[1]]") } !! $k == 2 ?? do { my $a = tree($depth - 1); (Foo::Bar[$a[0]], "Bar[$a[1]]") }
    !! do { my ($a, $b) = tree($depth - 1), tree($depth - 1); (Foo::Bar::Baz[$a[0], $b[0]], "Baz[$a[1],$b[1]]") } }
law '.^shortname keeps the arguments and drops the packages, of the role and of every argument', (^60).map({ tree(1 + rnd(3)) }).List, -> $type, $want { str-is($type.^shortname, $want) && str-is($type.^name.subst(/<[\w:]>+ '::'/, '', :g), $want) };
law 'the same for an object of it',                      (^30).map({ my $t = tree(2); $t[1].contains('[') ?? $t !! (Foo[$t[0]], "Foo[$t[1]]") }).List, -> $type, $want { str-is($type.new.^shortname, $want) };

# ---- $! $/ $0 ----
law '$! and $/ may be declared again, and are then ordinary variables', @ints.head(15).List, -> $v { ('$!' => EVAL("my \$!; \$! = $v; \$!") === $v, '$/' => EVAL("my \$/; \$/ = $v; \$/") === $v, 'with a value' => EVAL("my \$! = $v; my \$/ = {$v + 1}; (\$!, \$/)") eqv ($v, $v + 1), 'proto' => (try EVAL('my proto $!; 1')) eqv 1 && (try EVAL('my proto $/; 1')) eqv 1) };
law 'the $/ of a program itself cannot be assigned to',  ('$/ = "foo"', "\$/ = 'foo'", '$/ = "\n"').List, -> $src { throws-a({ EVAL $src }) };
law '$0, $1 ... are $/[0], $/[1] ..., of whatever is bound to $/', int-lists(:n(30)).grep(*.elems > 4).List, -> $l { my $/ := $l.List; $0 === $l[0] && $1 === $l[1] && $4 === $l[4] };
class MyMatch { method AT-POS($x) { "foo$x" }; method AT-KEY($k) { "key$k" } }
law 'also when that is an object of one\'s own, with its subscripts', (1 .. 3).list, -> $ { my $/ := MyMatch.new; ($0, $4, $12) eqv ('foo0', 'foo4', 'foo12') && $<ab> eq 'keyab' };
class OldMatch { method postcircumfix:<[ ]>($x) { "foo$x" } }
law 'or with a postcircumfix:<[ ]> method',              [1], -> $ { my $/ := OldMatch.new; same-str($0, 'foo0') && same-str($4, 'foo4') };

# ---- .raku ----
my @marks = 0x301, 0x308, 0x30C, 0x327, 0x20DD, 0x5B0;
my @odd   = flat (0 .. 31), 0x7F, (0x80 .. 0x9F), 0xAD, 0x200B .. 0x200F, 0x2028, 0x2029, 0x2066, 0xE000, 0xFEFF, 0xFFFE, 0x1F468;
my @meaning = 0x22, 0x5C, 0x24, 0x40, 0x7B, 0x26, 0x25;      # those that mean something in a string
sub there-and-back($c) { my $s = $c.chrs; my $r = $s.raku; ('back' => str-is(EVAL($r), $s), 'visible' => !$r.match(/<:Cc>/)) }
law '.raku of a string of controls, marks and quotes gives it back', (|@marks.map({ [$_] }), |(|@odd, |@meaning).map({ [$_] }), |pairs-of(@odd, @marks, :n(60)).map({ [|$_] }), |(^60).map({ [ (^(1 + rnd(6))).map({ one-of((|@odd, |@marks, 0x61, 0x126)) }) ] }).eager).map(*.item).List, -> $c { there-and-back($c) };
law 'also of a quote, a backslash, a sigil or a brace with a mark on it', (@meaning X @marks).map({ [|$_] }).map(*.item).List, -> $c { there-and-back($c) };
law 'a letter that needs no escape gets none',           ('a' .. 'z', 'Ħ', 'é', 'Ж', '日', '☃', '😂').flat.List, -> $c { str-is($c.raku, '"' ~ $c ~ '"') };
law 'a Blob or Buf round-trips',                         strings(:n(30)), -> $s { my Blob $b = $s.encode; my $buf = Buf.new($b.list); my $b16 = blob16.new(1, 65535, $s.chars); $b.raku.EVAL eqv $b && $b.raku.EVAL.decode('utf8') eq $s && $buf.raku.EVAL eqv $buf && $b16.raku.EVAL eqv $b16 };
law 'a Capture, and a list of them, round-trip',         (|(((1, 2, 3), 'a'),), |pairs-of(int-lists(:n(30)), @words, :n(30))).List, -> $l, $w { my $c = \(|$l, |($w => 1).Capture); my $list = (\(|$l), \(1, 2), $c, \()); $c.raku.EVAL eqv $c && $list.raku.EVAL eqv $list };
law '.raku of a hyper operator on nested arrays is that of the arrays it stands for', int-lists(:n(30)).grep(*.elems > 1).List, -> $l { my @neg = -« ([|$l], 3); my @want = [|$l.map(-*)], -3; @neg eqv @want && str-is(@neg.item.raku, @want.item.raku) && str-is(@neg.item.raku, '$[[' ~ $l.map(-*).join(', ') ~ '], -3]') };
law 'a coercion type in a signature shows in .raku and .gist', ('Int(Cool)', 'Str(Any)', 'Rat(Str)', 'Int()', 'Num(Int)').List, -> $t { my $s = EVAL(":($t \$a)"); my $full = $t.subst('()', '(Any)'); $s.raku eq ":($t \$a)" | ":($full \$a)" && $s.gist.contains($full.substr($full.index('(')) | $t) };
law '.raku of the metaobject of a type is a text',       (Int, Any, Elsewhere, OldMatch, Order).List, -> $t { $t.HOW.raku ~~ Str:D && $t.HOW.raku.chars > 0 };
law 'and the metaobject itself when it is run',          [1], -> $ { EVAL(OldMatch.HOW.raku) === OldMatch.HOW };

# ---- structures that hold themselves ----
law 'an array, a hash or both that hold themselves are indexed as deep as one likes', (|((42, 3),), |pairs-of(@ints, (1 .. 12).list, :n(40))).List, -> $v, $n { my $a = [$v]; $a[1] = $a; my $h = { a => $v }; $h<b> = $h; my $x = [$v]; my $y = { a => 23 }; $x[1] = $y; $y<b> = $x; my ($p, $q, $r) = $a, $h, $x; for ^$n { $p = $p[1]; $q = $q<b>; $r = $r[1]<b> };
    ('array' => $p[0] === $v && $p === $a, 'hash' => $q<a> === $v && $q === $h, 'mixed' => $r[0] === $v && $r[1]<a> == 23, '.raku' => $a.raku.chars > 0 && $a.raku.EVAL.raku.chars > 0 && $h.raku.chars > 0 && $x.raku.chars > 0) };
law 'an element assigned an array with its old self in it does not hold itself', @words, -> $w { my %h; %h{$w} = [%h{$w}]; my @a; @a[2] = [@a[2]]; my %g = $w => 5; %g{$w} = [%g{$w}]; ('undefined' => %h{$w}.elems == 1 && !%h{$w}[0].defined && %h{$w} !=== %h{$w}[0], '.raku' => %h{$w}.raku eq '$[Any]' | '[Any]', 'array' => @a[2].elems == 1 && !@a[2][0].defined, 'a value' => %g{$w} eqv [5]) };

# ---- declarations with parentheses ----
law 'my (@a) = list is an assignment to the array, all of it', int-lists(:n(30)), -> $l { my @src = $l.list; my (@c) = @src; my $i = 0; $i++ for @c; my ($x, @rest) = |@src, 7; ('elements' => $i == $l.elems && @c eqv [|$l], 'own copy' => do { @c.push: 1; @src.elems == $l.elems }, 'after a scalar' => $x === (|@src, 7)[0] && @rest eqv [(|@src, 7)[1 .. *]]) };

done-laws;
