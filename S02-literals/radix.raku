# Laws behind roast/S02-literals/radix.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @nat   = naturals(:n(60));
my @bases = (2 .. 36).list;
my @nb    = pairs-of(@nat, @bases, :n(200));

# An underscore between every two digits of some places: still the same number.
sub underscored(Str $digits) {
    $digits.comb.kv.map(-> $i, $c { $i > 0 && rnd(3) == 0 ?? "_$c" !! $c }).join
}

# ---- :N<digits> ----
law ':N<digits> is the Int that .base(N) wrote',      @nb, -> $n, $b { same(EVAL(":{$b}<{$n.base($b)}>"), $n) };
law ':N<digits> takes lower-case digits too',         @nb, -> $n, $b { same(EVAL(":{$b}<{$n.base($b).lc}>"), $n) };
law ':N<digits> allows single underscores between digits', @nb, -> $n, $b { same(EVAL(":{$b}<{underscored $n.base($b)}>"), $n) };
law ':N<digits> agrees with parse-base',              @nb, -> $n, $b { my $s = $n.base($b); same(EVAL(":{$b}<$s>"), $s.parse-base($b)) };
law ":N('digits') agrees with :N<digits>",            @nb, -> $n, $b { my $s = $n.base($b); same(EVAL(":{$b}('$s')"), EVAL(":{$b}<$s>")) };
law ':N($string) converts a string at run time',      @nb, -> $n, $b { my $s = $n.base($b); same(EVAL(":{$b}(\$s)"), $n) };
law 'a string ":N<digits>" numifies to the number',   @nb, -> $n, $b { same(+":{$b}<{$n.base($b)}>", $n) };
law ':N<11> is N + 1',                                @bases, -> $b { same(EVAL(":{$b}<11>"), $b + 1) };
law ':N<10> is N and :N<0> is 0',                     @bases, -> $b { ('10' => same(EVAL(":{$b}<10>"), $b), '0' => same(EVAL(":{$b}<0>"), 0)) };
law 'leading zeros do not change :N<digits>',         @nb, -> $n, $b { same(EVAL(":{$b}<000{$n.base($b)}>"), $n) };
law 'a minus before :N<digits> negates it',           @nb, -> $n, $b { same(EVAL("-:{$b}<{$n.base($b)}>"), -$n) };

# ---- the prefixes ----
law '0x, 0o, 0b and 0d literals', @nat, -> $n {
    ('0x' => same(EVAL('0x' ~ $n.base(16)), $n), '0o' => same(EVAL('0o' ~ $n.base(8)), $n),
     '0b' => same(EVAL('0b' ~ $n.base(2)), $n),  '0d' => same(EVAL('0d' ~ $n), $n)) };
law '0x takes lower-case digits and underscores', @nat, -> $n {
    ('lc' => same(EVAL('0x' ~ $n.base(16).lc), $n), '_' => same(EVAL('0x' ~ underscored $n.base(16)), $n),
     '0b_' => same(EVAL('0b' ~ underscored $n.base(2)), $n), '0o_' => same(EVAL('0o' ~ underscored $n.base(8)), $n)) };
law 'the prefix forms agree with the :N<> forms', @nat, -> $n {
    ('16' => same(EVAL('0x' ~ $n.base(16)), EVAL(":16<{$n.base(16)}>")), '8' => same(EVAL('0o' ~ $n.base(8)), EVAL(":8<{$n.base(8)}>")),
     '2' => same(EVAL('0b' ~ $n.base(2)), EVAL(":2<{$n.base(2)}>")),     '10' => same(EVAL('0d' ~ $n), EVAL(":10<$n>"))) };
law 'a prefixed string numifies to the number', @nat, -> $n {
    ('0x' => same(+('0x' ~ $n.base(16)), $n), '0o' => same(+('0o' ~ $n.base(8)), $n),
     '0b' => same(+('0b' ~ $n.base(2)), $n),  '0d' => same(+('0d' ~ $n), $n)) };

# The radix of :N('...') is only a default: a prefix or a :M<> inside the string wins.
law "a prefix inside :N('...') overrides N", pairs-of(@nat, (2, 8, 10), :n(120)), -> $n, $b {
    ('0x' => same(EVAL(":{$b}('0x{$n.base(16)}')"), $n), '0o' => same(EVAL(":{$b}('0o{$n.base(8)}')"), $n),
     '0b' => same(EVAL(":{$b}('0b{$n.base(2)}')"), $n),  '0d' => same(EVAL(":{$b}('0d{$n}')"), $n)) };
# In base 16, b and d are digits, so only 0x and 0o are prefixes there.
law "in :16('...') 0x and 0o are prefixes, 0b and 0d are digits", @nat, -> $n {
    ('0x' => same(EVAL(":16('0x{$n.base(16)}')"), $n), '0o' => same(EVAL(":16('0o{$n.base(8)}')"), $n),
     '0b' => same(EVAL(":16('0b{$n.base(2)}')"), ('B' ~ $n.base(2)).parse-base(16)),
     '0d' => same(EVAL(":16('0d{$n}')"), ('D' ~ $n).parse-base(16))) };
law "a :M<> inside :N('...') overrides N", triples-of(@nat, (2, 8, 10, 16), (2, 8, 10, 16), :n(120)), -> $n, $b, $m {
    same(EVAL(":{$b}(':{$m}<{$n.base($m)}>')"), $n) };

# ---- fractions and exponents ----
my @frac = triples-of(@nat.grep(* < 2 ** 40), @bases, (1 .. 6).list, :n(200));
sub pointed($n, $b, $k) { my $s = $n.base($b); $s = '0' x ($k + 1 - $s.chars) ~ $s if $s.chars <= $k; $s.substr(0, *-$k) ~ '.' ~ $s.substr(*-$k) }

law ':N<int.frac> is the digits over N ** places',  @frac, -> $n, $b, $k { equal(EVAL(":{$b}<{pointed $n, $b, $k}>"), $n / $b ** $k) };
law ':N<int.frac> is a Rat when the fraction is not zero', @frac.grep(-> ($n, $b, $k) { $n % $b ** $k }).list, -> $n, $b, $k { EVAL(":{$b}<{pointed $n, $b, $k}>") ~~ Rat };
law ':N<m*N**e> is m * N ** e',                     @frac, -> $n, $b, $k { same(EVAL(":{$b}<{$n.base($b)}*{$b}**$k>"), $n * $b ** $k) };
law ':N<m*N**-e> is m / N ** e',                    @frac, -> $n, $b, $k { equal(EVAL(":{$b}<{$n.base($b)}*{$b}**-$k>"), $n / $b ** $k) };
law ':N<int.frac> written back by .base is the same text', @frac, -> $n, $b, $k {
    my $s = pointed($n, $b, $k); same-str(EVAL(":{$b}<$s>").base($b, $k), $s) };

# ---- :N[list] ----
my @lists = (^150).map({ my $b = 2 + rnd(rnd(2) ?? 99 !! 100000); ($b, [ (^(1 + rnd(6))).map({ rnd($b) }) ]) }).list;
law ':N[d, d, ...] is the sum of d * N ** place', @lists, -> $b, $d {
    same(EVAL(":{$b}[{$d.join(',')}]"), [+] $d.reverse.kv.map(-> $i, $v { $v * $b ** $i })) };
law ':N[list] agrees with :N<digits> up to base 36', pairs-of(@nat, @bases, :n(150)), -> $n, $b {
    same(EVAL(":{$b}[{$n.polymod($b xx *).reverse.join(',') || 0}]"), $n) };
law ":N[i, '.', f] has a fraction", @lists, -> $b, $d {
    equal(EVAL(":{$b}[{$d.join(',')},'.',{$d[0]}]"), ([+] $d.reverse.kv.map(-> $i, $v { $v * $b ** $i })) + $d[0] / $b) };

# ---- what is not a number ----
law 'a digit outside the radix is an error', pairs-of((2 .. 35).list, (0 .. 3).list, :n(100)), -> $b, $pos {
    my $bad = $b.base(36);                       # the first digit that base $b lacks
    my $s = '1' x $pos ~ $bad ~ '1' x (3 - $pos);
    !(try EVAL(":{$b}<$s>")).defined };
law 'an underscore that is not between two digits is an error', pairs-of(@nat.grep(* > 99), @bases, :n(100)), -> $n, $b {
    my $s = $n.base($b);
    ('doubled'  => !(try EVAL(":{$b}<{$s.substr(0, 1)}__{$s.substr(1)}>")).defined,
     'leading'  => !(try EVAL(":{$b}<_$s>")).defined,
     'trailing' => !(try EVAL(":{$b}<{$s}_>")).defined) };
law 'radix 0, 1 and above 36 do not take <digits>', (0, 1, 37, 38, 100), -> $b { !(try EVAL(":{$b}<0>")).defined };
law ':N(number) is an error: the argument must be a string', pairs-of(@bases, (1 .. 9).list, :n(60)), -> $b, $n {
    !(try EVAL(":{$b}($n)")).defined };

table 'radix-strings', (':16<FF>', ':16<ff.8>', ':2<1.1*2**10>', ':8<0x1F>', ':16<0b101>', ':16<dead_beef>', ':16<dead__beef>',
    ':16<_ff>', ':16<ff_>', ':16< ff >', ':37<10>', ':1<0>', ':10<1e3>', ':16<1e3>', ':3<12.>', ':3<.12>', ':10<-5>', '-:10<5>',
    ':۳<12>', ':16<8.0>', ':2<0.00>', ':10<1.0>', ':16<Ｆ>', ':36<Raku>', ':10[1,2,3]', ':60[12,34,56]', ":100[3,'.',14,16]", ':2[1,0,2]'),
    -> $s { EVAL $s };

done-laws;
