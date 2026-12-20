# Laws behind roast/S02-types/nil.t, undefined-types.t, mu.t and WHICH.t, the parts undefined.raku leaves out: where
# Nil comes from, what it answers, and type objects as strings.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @types  = (Any, Int, Str, Rat, Num, Bool, Array, Hash, Cool).List;
my @values = (False, True, 42, 0, 'x', '', 2.5, 3e0, (1, 2), [], {}, :a(1)).List;
# The value of a piece of code, and how many warnings it gave.
sub warnings(&code) { my $n = 0; my $v; { CONTROL { when CX::Warn { $n++; .resume } }; $v := code() }; ($v, $n) }

# Nil.
law 'code with nothing in it gives Nil', ('', '   ', '# nothing', 'do {}', 'do { }', 'if 1 {}', 'if 0 { 1 } else {}', 'unless 0 {}', 'if 0 { 1 } elsif 1 {}', 'sub f { }; f()', 'sub f { return }; f()', 'sub f { if 1 {} }; f()', 'sub f { do {} }; f()', '(-> { })()', 'given 1 { }', 'with 1 { }').List, -> $p { EVAL($p) === Nil };
law 'a list of nothing is defined, in a variable too', (1,), -> $ { my $y = (); my $z := (); ().defined && $y.defined && $y ~~ List && alike($y, ()) && $z.defined && ?().DEFINITE };
law 'Nil.new is Nil: undefined',         (1,), -> $ { !Nil.new.defined && Nil.new === Nil };
law '$/ and $! have Nil for their default, $_ has Any', (1,), -> $ { my sub fresh { ($/.VAR.default === Nil, $!.VAR.default === Nil, $_.VAR.default === Any) }; alike(fresh(), (True, True, True)) };
law 'Nil refuses to be stored to or pushed to, with and without arguments', <STORE push append prepend unshift ASSIGN-POS ASSIGN-KEY BIND-POS BIND-KEY>, -> $m { throws-a({ Nil."$m"() }) };
law 'Nil.ords is an empty Seq and Nil.chrs a null character, each with a warning', (1,), -> $ { my ($o, $on) = warnings({ Nil.ords }); my ($c, $cn) = warnings({ Nil.chrs }); ('ords' => $o ~~ Seq && equal($o.elems, 0), 'chrs' => same($c, "\0"), 'ords warns' => $on > 0, 'chrs warns' => $cn > 0) };
law 'a parameter with a default takes Nil', @values, -> $v { my sub f($x = $v) { 'called' }; f(Nil) eq 'called' && f() eq 'called' };
law 'the WHICH of Nil is its own, and an ObjAt', (|@types, |@values).List, -> \v { Nil.WHICH ~~ ObjAt && Nil.WHICH === Nil.WHICH && Nil.WHICH !=== v.WHICH && Nil.WHICH !=== Mu.WHICH };
law 'Nil, written out, is Nil',          (1,), -> $ { same-str(Nil.raku, 'Nil') && same-str(Nil.gist, 'Nil') && EVAL(Nil.raku) === Nil };

# Type objects.
law 'a type object as a string is empty, and still a Stringy', @types, -> $t { my ($s, $n) = warnings({ $t.Stringy }); my ($p, $m) = warnings({ ~$t }); same($s, '') && same($p, '') && $s ~~ Stringy && $p ~~ Stringy };
law 'making a string of a type object warns, by ~ and by .Stringy', @types, -> $t { my ($s, $n) = warnings({ $t.Stringy }); my ($p, $m) = warnings({ ~$t }); $n > 0 && $m > 0 };
law 'the gist of a type object is its name in parentheses', (|@types, Mu, Junction, Seq, Date).List, -> Mu $t { my $name = $t.^name; same-str($t.gist, "($name)") && same-str($t.raku, $name) };
law 'a typed array or hash knows the type of its elements, and keeps it when emptied', (Int, Str, Rat, Bool).List, -> $T { my ($a, $h) = EVAL "my {$T.^name} \@a; my {$T.^name} \%h; (\@a, \%h)"; my $of = $a.of === $T && $h.of === $T; $a[1] = Nil; $h<b> = Nil; my $gap = $a[1] === $T && $h<b> === $T; $a.STORE(Empty); $h.STORE(Empty); $of && $gap && $a.of === $T && $h.of === $T && $a.elems == 0 && $h.elems == 0 };

# Mu.
law 'the one-argument forms of =:=, eqv and === are True', @values, -> $v { infix:<=:=>($v) === True && infix:<eqv>($v) === True && infix:<===>($v) === True };
my Mu $mu = Mu.new;
law 'smartmatch with Mu and its instances: everything matches the type, an instance only itself', (($mu, $mu, True), ($mu, Mu, True), (Mu, $mu, True), (Mu, Mu, True), (Any, Mu, True), (Any.new, Mu, True), (42, Mu, True), (Any, $mu, False), (Any.new, $mu, False), (42, $mu, False)).List, -> Mu $l, Mu $r, $want { my $got = $l ~~ $r; same($got, $want) };
law 'an instance of Mu matches Mu and no other instance of Mu', (1,), -> $ { my $a = Mu.new; my $b = Mu.new; ($a ~~ Mu) === True && ($b ~~ $a) === False && (Mu ~~ Mu) === True && (Mu ~~ Any) === False && ($a ~~ Any) === False };

done-laws;
