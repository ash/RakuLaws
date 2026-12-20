# Laws behind roast/S06-currying/positional.t, named.t, slurpy.t and misc.t: the signature of what .assuming gives.
# Not covered: misc.t lines 17, 21, 23 (Array[T] for a parameter that is left, which shall read Array[Int]: no engine puts the type in).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = small-ints(:max(9));
my @words = words-domain(:n(20));

# ---- positional parameters ----

# An argument for each type a parameter may have; keys are "type sigil".
my $error = X::AdHoc.new(payload => 'foo');
my Int @ai = 1, 2; my Str @as = <a b>; my int8 @an = 1, 2; my X::AdHoc @ax = $error, $error; my Array[Int] @aai = $@ai, $@ai; my Array[Str] @aas = $@as, $@as; my Array[X::AdHoc] @aax = $@ax, $@ax;
my Int %hi = a => 1, b => 2; my Str %hs = a => 'A', b => 'B'; my X::AdHoc %hx = a => $error, b => $error; my Array[Int] %hai = a => $@ai, b => $@ai; my Array[Str] %has = a => $@as, b => $@as; my Hash[X::AdHoc] %hhx = a => $%hx, b => $%hx;
my %argument = ' $' => 1, 'Int $' => 1, 'Str $' => 'a', 'Str(Int) $' => 1, 'int8 $' => 1, 'X::AdHoc $' => $error, 'Array[Str] $' => $@as, 'Array[Int] $' => $@ai, 'Array[X::AdHoc] $' => $@ax, 'Array[Array[Int]] $' => $@aai, 'Array[Array[X::AdHoc]] $' => $@aax,
    ' @' => $[1], 'Int @' => $@ai, 'Str @' => $@as, 'Str(Int) @' => $@ai, 'int8 @' => $@an, 'Array[X::AdHoc] @' => $@aax, 'Array[Int] @' => $@aai, 'Array[Str] @' => $@aas, ' %' => { :1a, :2b }, 'Int %' => $%hi, 'Str %' => $%hs, 'Str(Int) %' => $%hi, 'Hash[X::AdHoc] %' => $%hhx, 'Array[Int] %' => $%hai, 'Array[Str] %' => $%has;
my @typed = %argument.keys.sort.grep(!*.starts-with(' ')).List;
# What may stand after the name: nothing, traits, a constraint, and for an optional one a ? or a default.
my @required = '', ' where { True }', ' is raw', ' is copy', ' is raw where { True }', ' is copy where { True }', ' is rw', ' is rw where { True }';
my @optional = '?', ' = DEFAULT', ' where { True } = DEFAULT', ' is raw = DEFAULT', ' is copy = DEFAULT', ' is raw where { True } = DEFAULT', ' is copy where { True } = DEFAULT';
my %default  = '$' => '4', '@' => '[4]', '%' => '{ :4a }';
# Which places are filled; a place left open before a filled one is a Whatever.
my @masks = (), (1,), (1, 1), (1, 1, 1), (0, 1), (1, 0, 1), (0,), (0, 0, 1);
sub a-parameter($kind, $name, $after) { my ($type, $sigil) = $kind.split(' ', 2); my $text = $after.subst('DEFAULT', %default{$sigil}); ($type ?? "$type " !! '') ~ $sigil ~ $name ~ $text }
# Only a parameter that is filled may be nameless.
sub a-case(@kinds, $after, @mask) { my @p = @kinds.kv.map(-> $i, $k { a-parameter($k, rnd(3) || !@mask[$i] ?? <a b c>[$i] !! '', $after) }); my @open = (^@p).grep({ !@mask[$_] }); %( all => @p.join(', '), open => @p[@open].join(', '), arguments => @mask.kv.map(-> $i, $m { $m ?? %argument{@kinds[$i]} !! * }).eager.List ) }
# The first parameter filled always, the other ways for one in three.
sub keep($mask) { $mask eqv (1,) || !rnd(3) }
my @cases = |(<$ @ %> X @required X @masks).grep({ keep(.[2]) }).map(-> ($s, $after, @mask) { $after.contains('rw') && $s ne '$' ?? Empty !! a-case(" $s" xx 3, $after, @mask) }),
    |(<$ @ %> X @optional X @masks.head(4)).grep({ keep(.[2]) }).map(-> ($s, $after, @mask) { a-case(" $s" xx 3, $after, @mask) }),
    |(@typed X @masks).grep({ keep(.[1]) }).map(-> ($kind, @mask) { my $like = @typed.grep(*.ends-with($kind.substr(* - 1))).List; a-case((one-of(($kind, one-of($like))), $kind, one-of($like)), '', @mask) });
my (@primed, @wanted);
EVAL @cases.kv.map(-> $i, %c { "\@primed[$i] = sub (%c<all>) \{ \}; \@wanted[$i] = :(%c<open>);" }).join("\n");
law 'a primed sub has the signature without the parameters that were filled, the others as they were written', (^@cases).List, -> $i { my $p = @primed[$i].assuming(|@cases[$i]<arguments>); !$p.can('Failure') && same-str($p.signature.raku, @wanted[$i].raku) or Mismatch.new(got => $p.signature.raku, want => @wanted[$i].raku, how => "of (@cases[$i]<all>) with " ~ @cases[$i]<arguments>.map({ $_ ~~ Whatever ?? '*' !! .raku }).join(', ')) };
law 'Nil is an argument and fills a place', [1], -> $ { same-str((sub ($a, $b) { }).assuming(Nil).signature.raku, :($b).raku) && same-str((sub ($, $b) { }).assuming(Nil).signature.raku, :($b).raku) };
law 'a literal left open stays a literal', (1 .. 9).list, -> $n { my &f = EVAL "sub (\$, $n) \{ \$?LINE \}"; my &p = &f.assuming(0); ('written' => same-str(&p.signature.raku, EVAL(":($n)").raku), 'called' => !exception-of({ p($n) }).defined, 'another' => throws-a({ p($n + 1) })) };

# ---- named parameters ----

# A named parameter: what stands before its default or mark, and its marks; primed, it is optional with the value as default.
my @heads = (':$N', ''), ('Int :$N', ''), (':N($x)', ''), (':N(:other($x))', ''), (':$N', ' where { True }'), (':$N', ' is raw where { True }'), (':$N', ' is copy where { True }'), ('Int :$N', ' where { True }'), (':$N', ' is raw');
my @marks = '', '?', '!', ' = 2';
sub a-name($head, $name, $mark) { $head[0].subst('N', $name).subst('$x', "\$x$name").subst('other', "other$name") ~ ($mark eq '?' | '!' ?? $mark ~ $head[1] !! $head[1] ~ $mark) }
my @names = (^@heads X @marks X <a b>).map(-> ($h, $mark, $which) { my $other = rnd(@heads.elems); my $om = one-of(@marks); my %p = a => ($which eq 'a' ?? (@heads[$h], $mark) !! (@heads[$other], $om)), b => ($which eq 'b' ?? (@heads[$h], $mark) !! (@heads[$other], $om)); %( which => $which, all => <a b>.map({ a-name(%p{$_}[0], $_, %p{$_}[1]) }).join(', '), want => <a b>.map({ a-name(%p{$_}[0], $_, $_ eq $which ?? ' = 1' !! %p{$_}[1]) }).join(', ') ) }).eager.List;
my (@by-name, @by-name-wanted);
EVAL @names.kv.map(-> $i, %c { "\@by-name[$i] = sub (%c<all>) \{ \}; \@by-name-wanted[$i] = :(%c<want>);" }).join("\n");
law 'a primed named parameter stays, as an optional one with the value for its default, its traits and constraint kept', (^@names).List, -> $i { my $p = @by-name[$i].assuming(|%( @names[$i]<which> => 1 )); !$p.can('Failure') && same-str($p.signature.raku, @by-name-wanted[$i].raku) or Mismatch.new(got => $p.signature.raku, want => @by-name-wanted[$i].raku, how => "of (@names[$i]<all>) with :@names[$i]<which>(1)") };
law 'a flag primes with True, under any name of the parameter, beside positionals', ((sub (:$a) { }, \(:a), :(:$a = True)), (sub (:$a!, :$b!) { }, \(:b), :(:$a!, :$b = True)), (sub ($a, $b, :$c) { }, \(1), :($b, :$c)), (sub ($a, $b, :$c) { }, \(1, :c), :($b, :$c = True)), (sub (:b(:c($a))!) { }, \(:c), :(:b(:c($a)) = True)), (sub (:b(:c($a))!) { }, \(:b), :(:b(:c($a)) = True))).map(*.item).List, -> $t { my (&f, $c, $want) := $t.list; same-str(&f.assuming(|$c).signature.raku, $want.raku) };

# ---- slurpy parameters ----

my @slurpy = ('*@b', '*@b', (), (1,), (1, *), (*, 2), (1, *, 2), (1, Nil), (Nil, 2), (1, Nil, 2)), ('$a, *@b', '*@b', (1,), (1, 2), (1, 2, *, 3), (1, 2, Nil, 3), (Nil, 2)), ('$a, *@b', '$a, *@b', (), (*,), (*, 2)), ('**@b', '**@b', (), (1,), (1, 2)), ('$a, $b, *@c, *%d', '$b, *@c, *%d', (1,)), ('$a, $b?, *@c', '$b?, *@c', (1,)), ('$a, *@b, *%c', '*@b, *%c', (1,), (1, 2, 3));
my @slurpy-cases = EVAL('(' ~ @slurpy.map({ "(sub ({.[0]}) \{ \}, :({.[1]}))" }).join(', ') ~ ')').kv.map(-> $i, $s { |@slurpy[$i].skip(2).map(-> $a { ($s[0], $a, $s[1]).item }) }).eager.List;
law 'priming leaves a slurpy parameter in the signature, however many arguments it was given', @slurpy-cases, -> &f, $given, $want { same-str(&f.assuming(|$given.list).signature.raku, $want.raku) };
law 'a named parameter before slurpy hashes is primed like others', (<a> X ('', '!')).map(*.List.item).List, -> $t { my ($which, $mark) = $t.list; my sub text($primed) { <a b c>.map(-> $n { ":\$$n" ~ ($n eq $primed ?? ' = True' !! $mark) }).list.kv.map(-> $i, $p { $i < 2 ?? "$p, *\%{<B C>[$i]}" !! $p }).join(', ') }; my ($f, $want) = EVAL "sub ({text('')}) \{ \}, :({text($which)})"; same-str($f.assuming(|%( $which => True )).signature.raku, $want.raku) };
law 'a one-argument slurpy: filled and given arguments make one list, and a single list is still taken apart', ((['a', 'b'], ['c', 'd', 'e']), |pairs-of(int-lists(:n(20)), int-lists(:n(20)), :n(12))).List, -> $p, $q { my sub one(+@x) { @x.raku }; my sub sorted(+@a, :$b) { (@a, $b) }; my &named = &sorted.assuming(:!b); my $nested := (1, 2, ($p.List, 3)); my @both = |$p.list, |$q.list;
    ('both' => @both.elems < 2 || same-str(&one.assuming(|$p.list)(|$q.list), @both.raku), 'a single list' => alike(named($nested)[0].List, (1, 2, ($p.List, 3))) && named($nested)[1] === False, 'other slurpies' => alike((sub (*@a, :$b) { @a.List }).assuming(:!b)($nested), (1, 2, |$p.list, 3)) && equal((sub (**@a, :$b) { @a.elems }).assuming(:!b)($nested), 1)) };

# ---- captures with signatures of their own ----

sub two-captures(|c ($a, $b?), |d ($c, $d?)) { "a$a b$b c$c d$d" }
sub with-names(|c ($a, $b?, :$e = 'e'), |d ($c, $d?, :e($f) = 'f'), *%g) { "a$a b$b c$c d$d e$e f$f" }
sub nameless($a, $b, *@, *%) { "a$a b$b" }
law 'several captures each see all the arguments, filled and given', pairs-of(@words, @words, :n(4)), -> $x, $y { my $want = "a$x b$y c$x d$y"; my $plain = "$want ee ff"; my $named = "$want eE fE";
    ('two captures' => same-str(&two-captures.assuming($x)($y), $want) && same-str(&two-captures.assuming(*, $y)($x), $want), 'with names' => same-str(&with-names.assuming($x)($y), $plain) && same-str(&with-names.assuming(*, $y)($x), $plain) && same-str(&with-names.assuming($x, *)($y), $plain),
     'a name filled' => same-str(&with-names.assuming($x, :e<E>)($y), $named) && same-str(&with-names.assuming(*, $y, :e<E>)($x), $named) && same-str(&with-names.assuming(:e<E>, $x)($y), $named) && same-str(&with-names.assuming($x, *, :e<E>)($y), $named), 'a name given' => same-str(&with-names.assuming($x)($y, :e<E>), $named)) };
law 'nameless slurpies take what is left over, whether filled or given', ((0 .. 4).list X (0, 1, 2)).map(*.List.item).List, -> $t { my ($k, $n) = $t.list; my @all = 1, 2, 'c', 'd'; my %names = (:a, :d).head($n); my %later = (:a, :d).skip($n); same-str(&nameless.assuming(|@all.head($k), |%names)(|@all.skip($k), |%later), 'a1 b2') };
law 'a nameless capture that unpacks', triples-of(@ints, @ints, @ints, :n(4)), -> $a, $b, $c { my sub six(| ($a, $b, $c, $d, $e, $f)) { ($a, $b, $c, $d, $e, $f) }; alike(&six.assuming($a, $b, $c)(1, 2, 3), ($a, $b, $c, 1, 2, 3)) };

# ---- captured types ----

my @captured = ('::T $a, $b, :$c', 1, '$b, :$c'), ('::T $a, T $b, T :$c', 1, 'Int $b, Int :$c'), ('::T $a, T $b, T :$c', 'a', 'Str $b, Str :$c'), ('::T $a, T $b, T :$c', 1e0, 'Num $b, Num :$c'), ('::T $a, T @b, T :@c', 1, 'Int @b, Int :@c'), ('::T $a, T @b, T :@c', 'a', 'Str @b, Str :@c'), ('::T $a, T %b', 1, 'Int %b');
my @captured-made = EVAL('(' ~ @captured.map({ "(sub ({.[0]}) \{ \}, :({.[2]}))" }).join(', ') ~ ')').eager.List;
law 'a type captured by a filled parameter is that type in the rest of the signature', (^@captured).List, -> $i { same-str(@captured-made[$i][0].assuming(@captured[$i][1]).signature.raku, @captured-made[$i][1].raku) };
law 'also when the parameters of that type are filled too', [1], -> $ { same-str((sub (::T $a, T $b, T :$c) { }).assuming(1, 1).signature.raku, :(Int :$c).raku) && same-str((sub (::T $a, T @b, T :@c) { }).assuming(1, Array[Int].new(1)).signature.raku, :(Int :@c).raku) };
law 'a captured type is the type of the elements of an array or a hash after it', pairs-of(@ints, @words), -> $n, $w { my sub a(::T $a, T @b) { "$a:{@b.join(' ')}" }; my sub p(::T $a, Positional[T] $b) { "$a:{$b.join(' ')}" }; my sub h(::T $a, T %h) { "$a:%h<a b>" }; my sub s(::T $a, Associative[T] $h) { "$a:$h<a b>" }; my Int @i = $n, 137; my Str @s = $w, 'x'; my Int %i = a => $n, b => 137; my Str %s = a => $w, b => 'x';
    ('arrays' => same-str(a(42, @i), "42:$n 137") && same-str(a('y', @s), "y:$w x") && same-str(p(42, @i), "42:$n 137"), 'hashes' => same-str(h(42, %i), "42:$n 137") && same-str(h('y', %s), "y:$w x") && same-str(s(42, %i), "42:$n 137"), 'others' => throws-a({ a(42, @s) }) && throws-a({ a('y', @i) }) && throws-a({ h(42, %s) })) };

law 'a captured type inside Array[T] is bound by the argument before it: what is left is the named parameter', (1, 42, -3), -> $n { my &f = sub (::T $a, Array[T] $b, Array[Int] :$c) { }; same-str(&f.assuming($n, $(Array[Int].new)).signature.raku, :(Array[Int] :$c).raku) };
law 'with the captured type bound, what is left of Array[T] names the type that it is', (('Array[T] $b, Array[Int] :$c', 'Array[Int] $b, Array[Int] :$c'), ('Array[Array[T]] $b, Array[Array[Int]] :$c', 'Array[Array[Int]] $b, Array[Array[Int]] :$c'), ('Array[Positional[T]] $b, Array[Positional[Int]] :$c', 'Array[Positional[Int]] $b, Array[Positional[Int]] :$c'), ('Hash[T] $b', 'Hash[Int] $b')), -> $was, $is { my &f = EVAL "sub (::T \$a, $was) \{ }"; same-str(&f.assuming(1).signature.raku, (EVAL ":($is)").raku) };

done-laws;
