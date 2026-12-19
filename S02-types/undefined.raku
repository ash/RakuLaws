# Laws behind roast/S02-types/nil.t, mu.t and undefined-types.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @types   = Any, Mu, Int, Str, Num, Rat, Bool, Array, Hash, List, Pair, Code, Cool, Numeric, Real, Positional;
my @values  = flat ints(:n(20)), rats(:n(10)), strings(:n(20)), True, False, 0e0, NaN;
my @methods = <foo bar no-such-method made-up frobnicate JustAnyMethod>;
my @keys    = words-domain(:n(30));

# Type objects.
law 'a type object is undefined, false, and its own type', @types, -> \t {
    ('defined' => !t.defined && !defined(t) && !t.DEFINITE, 'false' => !t, 'WHAT' => t.WHAT === t, '~~' => t ~~ t && t ~~ Mu, ':U' => t ~~ Mu:U && !(t ~~ Mu:D),
     'gist' => same-str(t.gist, '(' ~ t.^name ~ ')'), 'raku' => same-str(t.raku, t.^name), '//' => (t // 7) == 7, 'andthen' => (t andthen 7) === Empty || !(t andthen 7).defined,
     'orelse' => (t orelse 7) == 7, 'with' => do { my $seen = 0; with t { $seen = 1 }; without t { $seen += 2 }; $seen == 2 }) };
law 'a value is defined, and its type object is not', @values, -> $v { $v.defined && defined($v) && $v.DEFINITE && !$v.WHAT.defined && $v ~~ $v.WHAT && ($v // 7) === $v && $v.WHAT.WHAT === $v.WHAT
    && ($v andthen 7) == 7 && ($v orelse 7) === $v };
law 'a type object in a string is empty and warns; in a number it is 0', @types.grep({ $_ ~~ Any }).list, -> \t { my $warned = 0;
    my $s = do { CONTROL { when CX::Warn { $warned++; .resume } }; ~t }; same-str($s, '') && $warned == 1 && same-str(t.Stringy, '') && ('a' ~ $s) eq 'a' && (~t) ~~ Stringy };
law 'a variable holds its type object until it is given a value', [1], -> $ { my $any; my Int $int; my Str $str; my @a; my %h; my Int @typed;
    $any === Any && $int === Int && $str === Str && !$any.defined && @a.defined && %h.defined && @a[0] === Any && %h<k> === Any && @typed[0] === Int && !@typed[0].defined };

# Mu.
law 'Mu is above everything; Any is the default',  (flat @types, @values), -> \v { v ~~ Mu && (v.WHAT === Mu || v ~~ Any || v ~~ Junction) && Mu !~~ Any && Any ~~ Mu && !Mu.defined && Mu.new.defined && Mu.new ~~ Mu:D };
law 'self, WHAT, WHICH and === on anything',       @values, -> $v { $v.self === $v && $v.WHAT === $v.WHAT.WHAT && $v.WHICH eqv $v.WHICH && $v.WHICH ~~ ObjAt && ($v =:= $v) && $v.so === ?$v && $v.not === !$v
    && $v.item === $v };
law '=:= is identity of containers, === of values', @values, -> $v { my $a = $v; my $b = $v; my $c := $a; ($a =:= $c) && !($a =:= $b) && ($a === $b || is-nan($v)) && infix:<=:=>($a) && infix:<===>($a) && infix:<eqv>($a) };
law 'a Mu variable can hold anything, also a Junction', @values, -> $v { my Mu $m = $v; my Mu $j = 1 | 2; my sub f(Mu $x) { $x.WHAT }; $m === $v && $j ~~ Junction && f($j) === Junction && f($v) === $v.WHAT };
law 'defined-or on types: T:D and T:U in smartmatch', (flat @values, Int, Str, Any), -> $x { ($x ~~ Any:D) === $x.defined && ($x ~~ Any:U) === !$x.defined && ($x ~~ Mu:_) };

# Nil.
law 'Nil is undefined, false, and is itself', [1], -> $ { !Nil.defined && !Nil && Nil === Nil && Nil.WHAT === Nil && same-str(Nil.gist, 'Nil') && same-str(Nil.raku, 'Nil')
    && Nil ~~ Nil && Nil ~~ Cool && !(Nil ~~ Int) && (Nil // 1) == 1 };
law 'any method on Nil is Nil again, and so is any subscript', pairs-of(@methods, @keys), -> $m, $k { my \nil = Nil; nil."$m"() === Nil && nil."$m"()."$k"() === Nil && nil[0] === Nil && nil{$k} === Nil && nil[3]{$k}[1] === Nil && nil.foo.bar[2]<x> === Nil };
law 'what gives no value gives Nil',              (-5 .. 5).list, -> $x { my sub empty { }; my sub bare { return }; my sub branch { if $x > 100 { 1 } }; my sub ret-nil { return Nil };
    empty() === Nil && bare() === Nil && !branch().defined && ret-nil() === Nil && (do if $x > 100 { 1 }) === Empty && (try die 'x') === Nil && ('abc' ~~ /z/) === Nil && [1, 2][5] === Any && (1, 2)[5] === Nil };
law 'assigning Nil puts a variable back to its default', @values, -> $v { my $any = $v; $any = Nil; my Int $int = 3; $int = Nil; my $d is default(42) = $v; $d = Nil; my @a = $v, $v; @a[0] = Nil; my Int @t = 1, 2; @t[1] = Nil;
    my %h = k => $v; %h<k> = Nil; my Int %th = a => 1; my $got = (%th<a> = Nil);
    ('scalar' => $any === Any, 'typed' => $int === Int, 'default' => $d == 42, 'array' => @a[0] === Any && @a.elems == 2, 'typed array' => @t[1] === Int && @t.elems == 2,
     'hash' => %h<k> === Any && (%h<k>:exists), 'typed hash' => $got === Int && %th.of === Int) };
law 'Nil can be bound, passed and returned as itself', [1], -> $ { my $b := Nil; my \nil = Nil; my sub pass($x) { $x }; my sub typed(Int $x) { $x }; my sub opt($x = Nil) { $x }; my sub mu(Mu $x) { $x };
    $b === Nil && pass(Nil) === Nil && mu(Nil) === Nil && opt() === Nil && !(try { typed(nil); 1 }) && (my $v is default(Nil)) === Nil };
law 'a list keeps Nil, an array turns it into its default', (0 .. 6).list, -> $n { my $list = (|(1 xx $n), Nil, 2); my @a = $list.list;
    $list.elems == $n + 2 && $list[$n] === Nil && @a.elems == $n + 2 && @a[$n] === Any && !@a[$n].defined };
law 'Nil refuses to be changed',                   <push unshift append prepend BIND-KEY ASSIGN-KEY BIND-POS ASSIGN-POS>, -> $m { !(try { Nil."$m"(0, 1); 1 }) };
law 'Nil as a string or a number: empty and 0, with a warning', [1], -> $ { my $warned = 0; my ($s, $n);
    { CONTROL { when CX::Warn { $warned++; .resume } }; $s = ~Nil; $n = +Nil; }; same-str($s, '') && $n == 0 && $warned == 2 && alike(Nil.ords.List, ()) };
law 'for over Nil runs once, with Nil',             [1], -> $ { my $count = 0; my $seen = False; for Nil { $count++; $seen = $_ === Nil }; $count == 1 && $seen };
law '$/ and $! start as Nil, $_ as Any',            [1], -> $ { my sub fresh { $/ === Nil && $! === Nil && $_ === Any }; fresh() };

# Empty.
law 'Empty vanishes from a list, an array and an argument list', int-lists(:n(60)), -> $l { my @a = $l.list; @a.push(Empty); @a.unshift(Empty); my @b = |$l, Empty, |$l; my sub count(*@x) { +@x };
    equal(@a.elems, $l.elems) && equal(@b.elems, 2 * $l.elems) && equal(count(|$l, Empty), $l.elems) && Empty.elems == 0 && !Empty && ().defined && Empty ~~ Slip
    && (@a.push(Empty) =:= @a) && equal((Empty, |$l, Empty).elems, $l.elems) };
law 'assigning Empty empties an array or a hash; in a scalar it stays Empty', int-lists(:n(40)), -> $l { my @a = $l.list; @a = Empty; my %h = a => 1; %h = Empty; my $s = Empty;
    @a.elems == 0 && %h.elems == 0 && $s === Empty && alike($l.map({ $_ > 0 ?? $_ !! Empty }).List, $l.grep(* > 0).List) };
law 'sink runs its statement and gives Nil',        (0 .. 9).list, -> $x { my $i = 0; my $r = (sink $i = $x); my $b = sink { $i++ }; !$r.defined && !$b.defined && $i == $x + 1 };

table 'undefined-gist', (flat @types, Nil, Empty, Failure, Junction, Whatever), -> \t { t.gist ~ ' ' ~ t.raku ~ ' ' ~ t.defined };

done-laws;
