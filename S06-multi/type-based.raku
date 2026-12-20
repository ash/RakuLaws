# Laws behind roast/S06-multi/type-based.t, value-based.t, by-trait.t and lexical-multis.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(9)), ints(:n(30));
my @values = (|@ints.head(15), 2.5, -0.5, 1e0, 2+3i, 'a', '', '12', True, False, 0, 7, -1, 'seven', Int, Str, Rat, Any).map(*.item).eager.List;

# Candidates on one line of types, each narrower than the one before. Whatever subset is
# declared, and in whatever order, the narrowest that takes the value is called.
my @line = 'Mu $x', 'Any $x', 'Numeric $x', 'Real $x', 'Int $x', 'Int:D $x where * > 0';
my @takes = -> $ { True }, -> $v { $v ~~ Any }, -> $v { $v ~~ Numeric }, -> $v { $v ~~ Real }, -> $v { $v ~~ Int }, -> $v { $v ~~ Int:D && $v > 0 };
sub shuffled(@a) { my @b = @a; my @out; @out.push(@b.splice(rnd(+@b), 1)[0]) while @b; @out.item }
my @sets = (^40).map({ shuffled((^6).grep({ rnd(3) })) }).grep(*.elems).eager.List;
law 'the narrowest candidate that accepts the value is called, whatever the order of declaration', @sets, -> @set {
    my &f = EVAL 'my proto f(Mu $) {*}; ' ~ @set.map({ "my multi f(@line[$_]) \{ $_ \}; " }).join ~ '&f';
    my $bad;
    for 3, 0, -2, 2.5, 1e0, 1i, 'str', Int, Str, Mu -> Mu $v {
        my $want = @set.sort.reverse.first(-> $i { @takes[$i]($v) });
        my $e = exception-of({ f($v) });
        my $got = $e.defined ?? $e.^name !! ~f($v);
        $bad //= same-str($got, $want.defined ?? ~$want !! 'X::Multi::NoMatch') unless $got eq ($want.defined ?? ~$want !! 'X::Multi::NoMatch');
    }
    $bad // True };

my multi kind(Bool $)     { 'Bool' }
my multi kind(Int $)      { 'Int' }
my multi kind(Rat $)      { 'Rat' }
my multi kind(Str $)      { 'Str' }
my multi kind(Numeric $)  { 'Numeric' }
my multi kind($)          { 'Any' }
law 'dispatch on a set of types is the first that smartmatches, narrowest first', @values, -> $v {
    same-str(kind($v), $v ~~ Bool ?? 'Bool' !! $v ~~ Int ?? 'Int' !! $v ~~ Rat ?? 'Rat' !! $v ~~ Str ?? 'Str' !! $v ~~ Numeric ?? 'Numeric' !! 'Any') };

# Sigils are types too.
my multi sigil($)  { '$' }
my multi sigil(@)  { '@' }
my multi sigil(%)  { '%' }
my multi sigil(&)  { '&' }
law 'sigils dispatch as Positional, Associative and Callable', (1, 'a', (1, 2), [1, 2], 1 .. 3, {a => 1}, (a => 1), Map.new('a', 1), set(1), &say, -> { 1 }, Array, Hash).map(*.item).eager.List, -> $v {
    same-str(sigil($v), $v ~~ Positional ?? '@' !! $v ~~ Associative ?? '%' !! $v ~~ Callable ?? '&' !! '$') };
law 'typed arrays and hashes dispatch on the type of their values', int-lists(:n(40)), -> @l {
    my multi f(Int @)  { 'Int @' }
    my multi f(Str @)  { 'Str @' }
    my multi f(Int %)  { 'Int %' }
    my multi f(Str %)  { 'Str %' }
    my multi f($)      { 'other' }
    my Int @i = @l;
    my Str @s = @l.map(~*);
    my Int %i = @l.map({ "k$_" => $_ });
    my Str %s = @l.map({ "k$_" => ~$_ });
    ('Int @' => same-str(f(@i), 'Int @'), 'Str @' => same-str(f(@s), 'Str @'), 'Int %' => same-str(f(%i), 'Int %'), 'Str %' => same-str(f(%s), 'Str %'),
     'untyped' => same-str(f(@l), 'other')) };

# Two parameters: rock, paper, scissors over a generated table of winners.
my class Rock { }; my class Paper { }; my class Scissors { }
my multi wins(Rock $, Scissors $)  { 1 }
my multi wins(Paper $, Rock $)     { 1 }
my multi wins(Scissors $, Paper $) { 1 }
my multi wins(::T $, T $)          { 0 }
my multi wins($, $)                { -1 }
my multi wins-named(Rock $x, Scissors $y)  { 1 }
my multi wins-named(Paper $x, Rock $y)     { 1 }
my multi wins-named(Scissors $x, Paper $y) { 1 }
my multi wins-named(::T $x, T $y)          { 0 }
my multi wins-named($x, $y)                { -1 }
law 'dispatch on two types, with a type capture for the equal ones', (|pairs-of((0 .. 2).list, (0 .. 2).list, :n(40)), |(^3 X ^3).map(*.List)).List, -> $i, $j {
    my @t = Rock, Paper, Scissors;
    my $want = (0, -1, 1)[($j - $i) % 3];
    ('objects' => equal(wins(@t[$i].new, @t[$j].new), $want), 'types' => equal(wins(@t[$i], @t[$j]), $want), 'parameters with names' => equal(wins-named(@t[$i].new, @t[$j].new), $want) && equal(wins-named(@t[$i], @t[$j]), $want), 'against' => equal(wins(@t[$j], @t[$i]), -$want)) };
law 'a candidate narrower in one place and wider in another is ambiguous', @ints, -> $x {
    my multi f(Int $, Any $) { 1 }
    my multi f(Any $, Int $) { 2 }
    my multi g(Int $;; Any $) { 1 }
    my multi g(Any $;; Int $) { 2 }
    ('tie' => throws-a({ f($x, $x) }, X::Multi::Ambiguous), 'no tie' => equal(f($x, 'a'), 1) && equal(f('a', $x), 2), 'after ;; types do not count' => equal(g($x, $x), 1)) };

# Values and where clauses.
my multi value(0)                     { 'zero' }
my multi value(7)                     { 'seven' }
my multi value(-1)                    { 'minus one' }
my multi value(Int:D $x where * %% 2) { 'even' }
my multi value(Int $x)                { $x.defined ?? 'odd' !! 'type' }
my multi value('seven')               { 'word' }
my multi value($)                     { 'other' }
law 'a literal is narrower than its type', @values, -> $v {
    same-str(value($v), $v ~~ Int
        ?? ($v.defined ?? ($v == 0 ?? 'zero' !! $v == 7 ?? 'seven' !! $v == -1 ?? 'minus one' !! $v %% 2 ?? 'even' !! 'odd') !! 'type')
        !! $v eqv 'seven' ?? 'word' !! 'other') };
my multi fizz(Int $ where * %% 15) { 'FizzBuzz' }
my multi fizz(Int $ where * %% 5)  { 'Buzz' }
my multi fizz(Int $ where * %% 3)  { 'Fizz' }
my multi fizz(Int $n)              { $n }
law 'of candidates with where clauses, the first declared that matches', (1 .. 100).list, -> $n {
    same-str(~fizz($n), ($n %% 3 ?? 'Fizz' !! '') ~ ($n %% 5 ?? 'Buzz' !! '') || ~$n) };
law 'a where clause may use an earlier parameter', (([1, 2], [3, 4]), ([1], [2, 3, 4]), |pairs-of(int-lists, int-lists, :n(100))).List, -> @a, @b {
    my multi f(@p, @q where { @p.elems == @q.elems }) { 'same length' }
    my multi f(@p, @q)                                { 'other' }
    same-str(f(@a, @b), @a.elems == @b.elems ?? 'same length' !! 'other') };
law 'no candidate for the value is an X::Multi::NoMatch', @ints.grep(* != 0 | 1).list, -> $x {
    my multi f(0) { 1 }
    my multi f(1) { 1 }
    throws-a({ f($x) }, X::Multi::NoMatch) };

# Traits and coercions.
law 'a candidate with is rw takes the variables, the other one the values', @ints, -> $x {
    my multi f($v is rw) { $v = 'changed'; 'rw' }
    my multi f($v)       { 'ro' }
    my $var = $x;
    my @a = $x, $x;
    ('value' => same-str(f($x + 0), 'ro'), 'variable' => same-str(f($var), 'rw') && same-str($var, 'changed'), 'element' => same-str(f(@a[1]), 'rw') && @a[0] === $x && @a[1] eq 'changed') };
law 'a native candidate takes native variables', small-ints, -> $x {
    my multi f(int $)  { 'int' }
    my multi f(num $)  { 'num' }
    my multi f(str $)  { 'str' }
    my int $i = $x; my num $n = $x.Num; my str $s = ~$x;
    ('int' => same-str(f($i), 'int'), 'num' => same-str(f($n), 'num'), 'str' => same-str(f($s), 'str')) };
law 'a coercing candidate accepts what it coerces from, and gets it coerced', @ints, -> $x {
    my multi f(Int() $v) { $v }
    my multi f(Cool $v)  { 'Cool' }
    my class Other { method Int { $x } }
    ('Int' => same(f($x), $x), 'Str is Cool' => same-str(f('omg'), 'Cool'), 'an object' => same(f(Other.new), $x)) };

# Where a multi is seen.
law 'an inner multi adds to the outer ones, inside its block only', (1 .. 8).list, -> $n {
    my $code = '';
    for 1 .. $n -> $i { $code ~= "my multi f({ ('$' xx $i).join(', ') }) \{ $i \}; " ~ "\@r.push: (1 .. $n).map(\{ (try f(|(1 .. \$_))) // 0 \}).join; " ~ ($i < $n ?? '{ ' !! '') }
    my @r = EVAL 'my @r; { ' ~ $code ~ '}' x $n ~ '; @r';
    alike(@r.List, (1 .. $n).map(-> $i { (1 .. $n).map({ $_ <= $i ?? $_ !! 0 }).join }).List) };

done-laws;
