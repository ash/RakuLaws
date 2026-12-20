# Laws behind roast/S02-names-vars/contextual.t, fmt.t, list_array_perl.t, names.t, perl.t, signature.t,
# variables-and-packages.t and varnames.t: the values and programs of Roast itself, beside the laws of the other files.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub gives($src, $want) { my $got = EVAL $src; $got = $got.List if $got ~~ Seq; alike($got, $want) }
sub cases(*@c) { @c.map({ (.key, .value) }).List }

# ---- dynamic variables ----
my $ct = ｢sub foo { $*VAR }; my class CT { method foo { $*VAR }; method foo_priv { self!priv }; method !priv { $*VAR } }; my $o = CT.new; sub all { (foo(), $o.foo, $o.foo_priv, CT.foo, CT.foo_priv).join(' ') }; ｣;
law 'the nearest caller gives a sub, a method and a private method, of an object and of a class, their $*VAR', cases(
    $ct ~ ｢my @r; { my $*VAR = 'one'; @r.push: $*VAR, all(); { my $*VAR = 'two'; @r.push: $*VAR, all() }; @r.push: $*VAR, all() }; @r.List｣ => ('one', 'one one one one one', 'two', 'two two two two two', 'one', 'one one one one one'),
    $ct ~ ｢foo().defined｣ => False, ｢sub a1() { @*AR; @*AR.join('|') }; my @*AR = <foo bar>; a1()｣ => 'foo|bar', ｢sub a2() { &*CC('a') }; my &*CC = -> $x { 'b' ~ $x }; a2()｣ => 'ba', ｢sub f { $*lawsa }; our $*lawsa = 'h'; f()｣ => 'h', ｢sub f { %*lawsb }; our %*lawsb = a => 'h'; f().keys.List｣ => ('a',),
    ｢my @*INC; @*INC.push('not_a_directory'); package LawsFoo { our sub run() { return @*INC } }; LawsFoo::run()｣ => ['not_a_directory']), -> $src, $want { gives($src, $want) };
law 'a dynamic variable used before its declaration, or with a package, is refused and named', (('say $*a; my $*a;', X::Dynamic::Postdeclaration, '$*a'), ('my $*FOO::BAR = 2', X::Dynamic::Package, '$*FOO::BAR'), ('say $*OH::BAZ::WAZ', X::Dynamic::Package, '$*OH::BAZ::WAZ')).List, -> $src, $type, $symbol {
    my $e = exception-of({ EVAL $src }); $e ~~ $type && same-str($e.symbol, $symbol) || throws-a({ EVAL $src }, $type) };

# ---- fmt ----
law 'fmt of one thing, a list, a range, a pair and a hash', cases(
    ｢"Hi".fmt("[%s]")｣ => '[Hi]', ｢'3.141'.fmt("[%d]")｣ => '[3]', ｢(5.6).fmt('%f')｣ => '5.600000', ｢(1.3,2.4,3).fmt("%d", "_")｣ => '1_2_3', ｢my @list = 'a'..'c'; @list.fmt('<%s>', ':')｣ => '<a>:<b>:<c>', ｢my $list = ['a', 'b', 'c']; $list.fmt('[%s]', ',')｣ => '[a],[b],[c]', ｢my $list = ['a']; $list.fmt('<<%s>>', '!!!')｣ => '<<a>>',
    ｢(1..3).fmt('%02d', '/')｣ => '01/02/03', ｢(1..3).fmt｣ => '1 2 3', ｢my $pair = (100 => 'lovely'); $pair.fmt("%d ==> %s")｣ => '100 ==> lovely', ｢my @pairs = (100 => 'lovely'); @pairs.fmt("%d ==> %s", "\n")｣ => '100 ==> lovely', ｢my @pairs = (a => 1.3, b => 2.4); (@pairs.fmt("%s:%d", "_"), @pairs.fmt("(%s => %f)", ""))｣ => ('a:1_b:2', '(a => 1.300000)(b => 2.400000)'),
    ｢[1..3].fmt("%d")｣ => '1 2 3', ｢((1).fmt(), (1=>"a").fmt(), (1,2).fmt(), [1,2].fmt(), {1=>"a"}.fmt())｣ => ('1', "1\ta", '1 2', '1 2', "1\ta")), -> $src, $want { gives($src, $want) };
law 'fmt of a hash, in whatever order', (("%s:%d", '_', 'a:1_b:2', 'b:2_a:1'), ("%s:%d", Any, "a:1\nb:2", "b:2\na:1")).List, -> $f, $sep, $one, $two { my $hash = { a => 1.3, b => 2.4 }; my $got = $sep.defined ?? $hash.fmt($f, $sep) !! $hash.fmt($f); $got eq $one || same-str($got, $two) };

# ---- .raku ----
my @values = [], [ 42 ], [< a b c>], [ 3..42 ], [ [1,2,3], ], [[2,3],4,[6,8]], 42, 42/10, 4.2, sqrt(2), 3e5, Inf, -Inf, "a string", "", "\0", "\t", "\n", "\r\n", "\o7", '{', '}', '$a @string %with &sigils()', 'שלום', ?1, ?0,
    \(42), \(Inf), \(-Inf), \("string"), \(""), \(?1), \(?0), \Mu, (a => 1), :b(2).Pair, {}, { a => 42 }, { :a(1), :b(2), :c(3) }, { a => [1,2,3] }, { a => [1,2,3], b => [4,5,6] }, [ { :a(1) }, { :b(2), :c(3) } ], <a b c>, 0.219947518065601987e0, (1,), $(3, 4), (1, 2, 3);
law 'what Roast writes with .raku comes back: the same text, the same type, the same value', @values.map(*.item).List, -> $x { my $r = $x.raku; my $back = EVAL $r;
    ('a Str' => $r.WHAT === Str, 'again' => same-str($back.raku, $r), 'type' => $back.WHAT === $x.WHAT, 'gist of type' => same-str($back.WHAT.gist, $x.WHAT.gist), 'value' => $back eqv $x) };
law 'NaN, alone and in a Capture, a regex and a key list come back too', cases(｢NaN.raku.EVAL.raku｣ => 'NaN', ｢\(NaN).raku.EVAL.raku｣ => '\(NaN)', ｢(("f","oo","bar").keys.List).raku.EVAL｣ => (0, 1, 2), ｢(/foo/.raku.EVAL.raku eq /foo/.raku, /^.*$/.raku.EVAL.raku eq /^.*$/.raku, /foo/.raku.EVAL.WHAT.gist, ?('a foo' ~~ /foo/.raku.EVAL), ?('a fo' ~~ /foo/.raku.EVAL))｣ => (True, True, '(Regex)', True, False), ｢(1.0.WHAT.gist, 1.0.raku.EVAL.WHAT.gist)｣ => ('(Rat)', '(Rat)'),
    ｢my @l = (1, 2); append @l, EVAL (3, 4).raku; my @m = (1, 2); append @m, EVAL $(3, 4).raku; (+@l, +@m)｣ => (4, 3), ｢my @foo = ([-1, -2], -3); my @hyp = -« ([1, 2], 3); (@foo.item.raku, @hyp.item.raku)｣ => ('$[[-1, -2], -3]', '$[[-1, -2], -3]'), ｢my @a; ([0, 0], [1, 1]).grep({@a.push: .raku; 1}).eager; @a.map({ EVAL $_ }).List｣ => ([0, 0], [1, 1])), -> $src, $want { gives($src, $want) };
class Bug { has $.self is rw; method bind($x) { $!self = $x } }
class Item { has $.place is rw }
class Location { has @.items }
class Krach { has $!priv = 5; has $.change is rw = 'krach'; has @.list is rw; method init { $!change = 'changed'; @!list = 1, 2 } }
law 'objects that hold themselves or each other have a .raku and a .gist of finite length', (1,), -> $ { my $b = Bug.new; $b.bind($b); my $i = Item.new; my $l = Location.new(items => [$i]); $i.place = $l; my $a = [42]; $a[1] = $a; my $h = { a => 42 }; $h<b> = $h; my $m = [42]; my $n = { a => 23 }; $m[1] = $n; $n<b> = $m;
    ((Bug => $b, Item => $i, Location => $l, 'array' => $a, 'hash' => $h, 'both' => $m).map(-> (:$key, :$value) { $key => 0 < $value.raku.chars < 10000 && 0 < $value.gist.chars < 10000 }).List, 'array again' => $a.raku.EVAL.raku.chars > 0, 'deep' => $a[1][1][1][0] == 42 && $h<b><b><b><a> == 42 && $m[1]<b>[1]<b>[0] == 42).flat.List };
law '.raku of an object shows its attributes, changes with them, and comes back', (1,), -> $ { my $t = Krach.new; my $new = $t.raku; $t.init; my $init = $t.raku; ('changed' => $new ne $init, 'shown' => ?($new ~~ /<< krach >>/), 'back' => same-str($init.EVAL.raku, $init), 'value' => $init.EVAL.change eq 'changed' && $init.EVAL.list eqv [1, 2]) };
law 'the gist of a Match names each capture once, also after backtracking', ('/foo/bar/baz/', '/a/b', 'x/', '/').List, -> $path { my $m = $path ~~ m/^ $<dirname>=(.* '/'+)? $<basename>=(<-[\/]>+) '/'* $ /; my %count; for $m.gist.lines { %count{$0}++ if / ^ \s+ (\w+) \s+ '=>' / }; !$m || ('basename' => %count<basename> == 1, 'dirname' => (%count<dirname> // 0) == ($m<dirname>.defined ?? 1 !! 0)) };

# ---- names ----
package Lawsterrain { }
law 'a variable by its name and by its package, given in part or whole by another variable', cases(
    ｢my $mountain = 'Hill'; $Lawsterrain::mountain = 108; $Lawsterrain::Hill::mountain = 1024; our $river = 'Lawsterrain::Hill'; ($mountain, $Lawsterrain::mountain, $Lawsterrain::Hill::mountain, $Lawsterrain::($mountain)::mountain, $::($river)::mountain)｣ => ('Hill', 108, 1024, 1024, 1024),
    ｢$Lawsterrain::m2 = 109; $Lawsterrain::Hill::m2 = 1025; (Lawsterrain::<$m2>, Lawsterrain::Hill::<$m2>)｣ => (109, 1025), ｢my $bear = 2.16; ($bear, ::{'$bear'}, ::<$bear>)｣ => (2.16, 2.16, 2.16), ｢module LawsA { our sub _b() { 'sub A::_b' } }; LawsA::_b()｣ => 'sub A::_b', ｢sub self { 4 }; self()｣ => 4, ｢my \s = 42; sub m { return 42 }; (s, m)｣ => (42, 42), ｢class Class { }; Class.new ~~ Class｣ => True,
    ｢(rule => 1).^name｣ => 'Pair', ｢class Quox { }; Quox.new.^name｣ => 'Quox', ｢constant $i = 42; my $foo:bar«$i» = 'meow'; ($foo:bar«$i», $foo:bar<42>)｣ => ('meow', 'meow')), -> $src, $want { gives($src, $want) };
my @keywords = <foo package module class role grammar my our state let temp has augment anon supersede sub method submethod macro multi proto only regex token rule constant enum subset if unless while repeat for foreach loop given when default>;
law 'a sub may have the name of any keyword, alone with parentheses, or with -rest or \'rest after it', @keywords, -> $kw { ('alone' => EVAL("sub $kw \{ 1 \}; {$kw}();") == 1, '-rest' => EVAL("sub {$kw}-rest \{ 2 \}; {$kw}-rest;") == 2, "'rest" => EVAL("sub {$kw}'rest \{ 3 \}; {$kw}'rest;") == 3) };
my @forms = ｢<a b>:bar:baz<😂>｣, ｢«a b»:bar:baz«😂»｣, ｢['a','b']:bar:baz['😂']｣, ｢('a','b'):bar:baz('😂')｣;
law 'a name with several adverbs, declared in one form and used in any', (@forms X @forms).map(*.List).List, -> $def, $use { gives("my \$today:foo$def = 'Does this work?'; \$today:foo$use", 'Does this work?') };
law 'the names of variables that are refused, each with its error', (
    ('my Int a = 10;', X::Syntax::Malformed), ('my Int a;', X::Syntax::Malformed), ('my a = 10;', X::Syntax::Malformed), ('my a;', X::Syntax::Malformed), ('my $fo:o::b:ar = "bla"', X::Syntax::Confused), ('my $f!ao = "beh";', X::Comp), ('$/ = "foo"', Exception), ('Module.new', X::Undeclared::Symbols), ('my ::foo $x, say $x', Exception),
    ('OscarMikeGolf::whiskey_tango_foxtrot()', Exception), ('Test::bravo_bravo_quebec()', Exception), ('class LawsTestA { }; LawsTestA::frobnosticate(3, :foo)', Exception),
    (｢sub s($i is copy) { my @array; for 1..3 { @array.push($i); my $i = 1 } }; s(9);｣, X::Redeclaration::Outer), (｢sub s($i is copy) { my @array; for 1..3 { @array.push($i); my ($i) = 1 } }; s(9);｣, X::Redeclaration::Outer)).List, -> $src, $type { throws-a({ EVAL $src }, $type) };
law 'the message for a variable without a sigil says sigilless', ('my Int a = 10;', 'my Int a;', 'my a = 10;', 'my a;').List, -> $src { my $e = exception-of({ EVAL $src }); $e.message.contains('sigilless') };
law 'a unit module may not have the name of a pseudo-package', (<MY OUR PROCESS OUTER CALLER DYNAMIC COMPILING>.map({ ($_, X::PseudoPackage::InDeclaration) }), ('GLOBAL', Exception)).flat(:hammer).rotor(2).map(*.List).List, -> $name, $type { throws-a({ EVAL "unit module $name;" }, $type) };

# ---- scopes ----
law 'closures and the variables they keep', cases(
    ｢my @r; { my $a = 1; { my $a = 2; { my $a = 3; @r.push: $a, $OUTER::a, $OUTER::OUTER::a } } }; @r｣ => [3, 2, 1], ｢my $a = 3; my $sub = { $a++ }; { my $a = -10; ($a, $sub(), $sub(), $sub()) }｣ => (-10, 3, 4, 5), ｢my $sub = -> $stop { my $x = 3; if $stop { $x = 5 } else { $sub(1); $x } }; $sub(0)｣ => 3,
    ｢sub stomptest($stop) { my $x = 3; if $stop { $x = 5 } else { stomptest 1; $x } }; stomptest(0)｣ => 3, ｢{ my $a = 3; our sub lawsgrtz { $a++ } }; (&OUR::lawsgrtz(), &OUR::lawsgrtz(), &OUR::lawsgrtz())｣ => (3, 4, 5), ｢my $a; sub rmbl { $a++ }; my @r = rmbl(); $a++; @r.push: rmbl(); @r｣ => [0, 2],
    ｢my @r = foo(), foo(), foo(); my $a; sub foo { $a++ }; @r｣ => [0, 1, 2], ｢my @r = bar(), bar(), bar(); my $a = 3; sub bar { $a++ }; @r｣ => [0, 1, 2]), -> $src, $want { gives($src, $want) };

# ---- signatures ----
law 'signatures as values and in a binding', cases(
    ｢(:($a).WHAT.^name, :().WHAT === Signature)｣ => ('Signature', True), ｢my ($a) := \(3); $a｣ => 3, ｢my ($x,$y,$z) := (1,2,3); [$x, $y, $z]｣ => [1, 2, 3], ｢my ($x,@y,*@rest) := (42,[13,17],5,6,7); [$x, @y, @rest]｣ => [42, [13, 17], [5, 6, 7]], ｢my ($x?) := (); $x.defined｣ => False,
    ｢(:($a, $b) eqv (-> $a, $b {}).signature, :(Num $a, $b?, *@rest) eqv (-> Num $a, $b?, *@rest {}).signature)｣ => (True, True), ｢my sub foo ($a, $b) {}; (:($a) eqv &foo.signature, :($a, $b).params.elems == &foo.signature.params.elems)｣ => (False, True), ｢my @a = 1,2,3; my (@c) = @a; my $i = 0; $i++ for @c; $i｣ => 3,
    ｢my @list = 1..4; my (:@even, :@odd) := classify { $_ %% 2 ?? 'even' !! 'odd' }, @list; (@even, @odd)｣ => ([2, 4], [1, 3]), ｢(:(Int(Cool) $a).raku, :(Int(Cool) $a).gist.contains('(Cool)'))｣ => (':(Int(Cool) $a)', True)), -> $src, $want { gives($src, $want) };
law 'a Signature as a string is not empty', (':($a, $b)', ':()', ':(Int $a)').List, -> $src { my $s = quietly { ~EVAL($src) }; $s ~~ Str:D && $s.chars > 0 };
law 'an Int bound by a signature cannot be incremented', (1,), -> $ { my ($a) := \(3); throws-a({ $a++ }, X::Multi::NoMatch) && $a == 3 };

done-laws;
