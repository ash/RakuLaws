# Laws behind roast/S02-literals/char-by-name.t, char-by-number.t, quoting.t, array-interpolation.t, hash-interpolation.t,
# misc-interpolation.t, string-interpolation.t and sub-calls.t: character escapes by name and by control letter, what
# a string makes of an array, a hash, a block and bare sigils, and the ways to write a call.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }
sub all-of(@programs) { EVAL('(' ~ @programs.map({ "($_)" }).join(",\n") ~ ',)').List }
sub each-is(@programs, @want) { my @got = all-of(@programs); my $i = (^@want).first({ !(@got[$_] eqv @want[$_]) });
    $i.defined ?? Mismatch.new(got => @got[$i], want => @want[$i], how => @programs[$i]) !! @got == @want }

# ---- characters ----
law '\c and @, a capital or ? is a control character, whatever follows', ('@', |('A' .. 'Z'), '?').List, -> $c { my $n = $c.ord +^ 64;
    each-is(("\"\\c$c\"", "\"\\c{$c}a\"", "\"x\\c$c \"", "Q:b[\\c$c].ord"), (chr($n), chr($n) ~ 'a', 'x' ~ chr($n) ~ ' ', $n)) };
my @by-name = 'LINE FEED' => (10,), 'LF' => (10,), 'CARRIAGE RETURN' => (13,), 'CR' => (13,), 'NULL' => (0,), 'NEXT LINE' => (0x85,), 'ESCAPE' => (27,), 'BELL' => (0x1F514,), 'LEFT DOUBLE ANGLE BRACKET' => (0x300A,),
    'woman gesturing OK' => (0x1F646, 0x200D, 0x2640, 0xFE0F), 'man gesturing OK' => (0x1F646, 0x200D, 0x2642, 0xFE0F), 'LATIN SMALL LETTER A' => (0x61,);
law '\c[NAME] also knows the names of control characters, and the names of emoji sequences', @by-name.map({ (.key, .value) }).List, -> $name, $codes { alike(EVAL("\"\\c[$name]\"").ords.List, $codes.List) };
law 'a space between \x, \o or \c and its bracket is an error', (0x41, 0x6211, 0x263A, 0x31).List, -> $c {
    ('\x' => throws-a({ EVAL "\"\\x [{$c.base(16)}]\"" }, X::Backslash::UnrecognizedSequence), '\o' => throws-a({ EVAL "\"\\o [{$c.base(8)}]\"" }, X::Backslash::UnrecognizedSequence), '\c' => throws-a({ EVAL "\"\\c [$c]\"" }, X::Comp)) };
my @cp-lists = lists-of((0x41, 0x42, 0x20AC, 0x3B1, 0x1F427, 0x39, 0x5D, 0x20).List, :n(60), :max(4)).grep(*.elems).List;
law 'white space around the numbers in \x[ ], \o[ ] and \c[ ] does not matter, around the escape it is text, and a second ] is text too', @cp-lists, -> $l { my $s = $l.chrs;
    my @src = ((16, 'x'), (8, 'o'), (10, 'c')).map(-> ($b, $e) { my $in = $l.map(*.base($b)).List; |("\" \\$e\[ {$in.join(', ')} ] \"", "\" \\$e\[{$in.join(',')}]] \"", "\" \\$e\[{$in.join(',')}] \\$e\[{$in.join(',')}]3\"") });
    each-is(@src, (|(" $s ", " $s] ", " $s {$s}3") xx 3).List) };

# ---- arrays ----
my @arrays = flat int-lists(:n(40)), lists-of(('a', 'b ', ' b', "a\t", '', "c\nd", 'x y').List, :n(60), :max(4));
law '~@a, "@a[]" and "@a.[]" are the elements as they are, with one space between', @arrays, -> $l { my @a = $l.list; my $want = ''; for @a.kv -> $i, $x { $want ~= ' ' if $i; $want ~= $x }
    ('~' => str-is(~@a, $want), '[]' => str-is("@a[]", $want), '.[]' => str-is("@a.[]", $want), 'in text' => str-is("<@a.[]>@a[]", "<$want>$want")) };
law 'an array inside an array adds its own elements to the string', (|((<a b c d>.List, <e f g h>.List),), |pairs-of(@arrays, @arrays.grep(*.elems).List)).List, -> $p, $q { my @a = $p.list; @a.push([$q.list]); my $want = (|$p, |$q).join(' ');
    ('~' => str-is(~@a, $want), '[]' => str-is("@a[]", $want), '.[]' => str-is("@a.[]", $want)) };

# ---- hashes ----
my @hashes = lists-of(words-domain(:n(40)), :n(80), :max(6));
law '"%h[]", "%h<>" and "%h{}" are a line for each pair, key, tab and value, sorted by key', @hashes, -> $ks { my %h = $ks.kv.map(-> $i, $k { $k => $i }); my $want = %h.keys.sort.map({ "$_\t" ~ %h{$_} }).join("\n");
    ('[]' => str-is("%h[]", $want), '<>' => str-is("%h<>", $want), '{}' => str-is("%h{}", $want), 'in a block' => str-is("{%h[]}", $want), 'in text' => str-is("<%h<>>", "<$want>")) };
law 'a key in a string: a literal, a variable, a call or a string of its own, in every subscript', (|(('a', 42), ('b', 2)), |pairs-of(words-domain(:n(40)), ints(:n(20)))).List, -> $k, $v { my %h = $k => $v, zz => 1; my $foo = $k; my sub key { $k }; my $want = "a $v b";
    ('<<$k>>' => str-is("a %h<<$foo>> b", $want), '«$k»' => str-is("a %h«$foo» b", $want), '{call}' => str-is("a %h{key} b", $want), '{"k"}' => str-is("a %h{"$k"} b", $want), '{$k}' => str-is("a %h{$foo} b", $want),
     'literal' => str-is(%h<<zz>> ~ "%h<<zz>>%h«zz»%h{'zz'}%h{"zz"}", '11111')) };

# ---- blocks and expressions ----
law 'a variable declared in $( ) is there for the rest of the string and after it', ints(:n(40)), -> $v { my $s = "$(my $x = $v) $x"; my $t = "foo$(my $y = $v)bar"; my $u = "a $( my $z = $v + 4; "b$z" ) c";
    ('string' => str-is($s, "$v $v"), 'after' => $x == $v && $y == $v && $z == $v + 4, 'around' => str-is($t, 'foo' ~ $v ~ 'bar'), 'the last statement is the value' => str-is($u, 'a b' ~ ($v + 4) ~ ' c')) };
law '$( ) and { } of a list are its elements joined with spaces', pairs-of(int-lists(:n(40)), (2, 3).List), -> $l, $d { my $want = $l.grep({ $_ % $d }).map({ $_ * $_ }).join(' ');
    ('$( )' => str-is("$($_ * $_ if $_ % $d for $l.list)", $want), '{ }' => str-is("{($_ * $_ if $_ % $d for $l.list)}", $want), 'list' => str-is("$($l.list)", $l.join(' ')) && str-is("{ $l.list }", $l.join(' '))) };
law 'an empty block is the empty string, and line ends around a block are kept', strings(:n(40)), -> $s { ('{}' => str-is("a{}b{ }", 'ab'), 'alone' => str-is("{}", ''), 'line ends' => str-is("1
{ $s }

{ $s }
4", "1\n" ~ $s ~ "\n\n" ~ $s ~ "\n4")) };
law 'braces around a string keep the braces inside it as text', ascii-strings(:n(30)), -> $s { my $x = $s; ('qq{ }' => str-is(qq{a{$x}c}, 'a{' ~ $s ~ '}c'), 'qq[ ]' => str-is(qq[a{$x}c], 'a' ~ $s ~ 'c'), 'a call' => str-is(qq{a{chr 98}c}, 'a{chr 98}c')) };
law 'what stands after a variable and is no part of it is text', strings(:n(40)), -> $s { my $x = $s; my &func = { 'called' };
    ('backslash' => str-is("to $x\</a>", 'to ' ~ $s ~ '</a>'), '#' => str-is("to $x #raku.", 'to ' ~ $s ~ ' #raku.'), '# at once' => str-is("$x#1", $s ~ '#1'), '. ()' => str-is("&func. () is", '&func' ~ '. () is'), '()' => str-is("&func() is", 'called is')) };
law 'a method by a quoted name is called in a string, and by a name with a space in it not', words-domain(:n(40)), -> $w { my $x = $w;
    ("''" => str-is("|$x.'uc'()|", '|' ~ $w.uc ~ '|'), '""' => str-is("|$x."uc"()|", '|' ~ $w.uc ~ '|')) };
law 'a quoted method name with white space in the quotes at the end is an error', ('"|$x."f "()"', '"|$x." f"()"', '"$x."u c"()|"').List, -> $src { my $x = 1; throws-a({ EVAL $src }) };
# Runs of % @ and &, each followed by a letter, a space or the end.
my @sigils = (^120).map({ (^(1 + rnd(4))).map({ (^(1 + rnd(6))).map({ one-of(<% @ &>) }).join ~ one-of(('', 'one', ' ', ' two ', '.', '-')) }).join }).List;
our $dx = 'DX';
law 'sigils in a row with nothing to interpolate are text, and a variable after them still interpolates', @sigils.rotor(12).map(*.List.item).List, -> $row {
    each-is($row.map({ |('"' ~ $_ ~ '"', '"' ~ $_ ~ '$dx"') }).List, $row.map({ |($_, $_ ~ 'DX') }).List) };

# ---- calls ----
law 'a call without arguments, with one, with two and with a name, in every spelling', (|((1, 2),), |pairs-of((0 .. 30).list, (0 .. 30).list, :n(40))).List, -> $a, $b { my sub foo(*@p, *%n) { "@p[]|" ~ %n.sort.map({ .key ~ .value }).join(',') };
    ('none' => (foo, foo(), &foo(), &foo.(), &foo\ .(), &foo\.()) eqv ('|' xx 6).List, 'one' => (foo($a), (foo $a), &foo.($a), &foo\ .($a)) eqv ("$a|" xx 4).List, 'two' => ((foo $a, $b), foo($a, $b), &foo.($a, $b), &foo\ .($a, $b)) eqv ("$a $b|" xx 4).List,
     'named' => ((foo :bar), foo(:bar), &foo.(:bar), &foo\.(:bar), &foo\ .(:bar)) eqv ('|barTrue' xx 5).List) };
law 'a name with a quote or a colon pair written straight after it is no call', ("foo'...'", 'foo"x"', 'foo:bar', 'foo:bar<x>').List, -> $src { throws-a({ EVAL 'sub foo(*@a, *%n) { 1 }; ' ~ $src ~ ';' }, X::Comp) };
law 'f.method calls f and then the method; f .method calls the method of $_ for it', (|(('First', 'second'), ('a', 'b')), |pairs-of(words-domain(:n(20)), words-domain(:n(20)), :n(40))).List, -> $v, $w { my sub first { $v }; my sub one($x) { "<$x>" }; $_ = $w;
    ('f.uc' => str-is(first.uc, $v.uc), 'f.uc.chars' => equal(first.uc.chars, $v.uc.chars), 'f .uc' => str-is((one .uc), "<{$w.uc}>")) };
law 'f .(x) calls $_ with x, and its result is what f gets', (|((1, 30),), |pairs-of((1 .. 20).list, (2 .. 20).list, :n(60))).List, -> $a, $b { my sub up($x) { $x + 1 }; $_ = sub ($x) { $x - 1 };
    ('f (x) * y' => equal((up ($a + 2) * $b), ($a + 2) * $b + 1), 'f(x) * y' => equal(up($a + 2) * $b, ($a + 3) * $b), 'f .(x) * y' => equal((up .($a + 2) * $b), ($a + 1) * $b + 1)) };

done-laws;
