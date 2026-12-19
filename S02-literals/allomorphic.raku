# Laws behind roast/S02-literals/allomorphic.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

# The text of a number, and the number: Ints, decimals, Nums with an exponent, complex.
my @int-texts = ints(:n(60)).map({ (~$_, $_) }).list;
my @rat-texts = (^80).map({ my $n = rnd(2000001) - 1000000; my $k = 1 + rnd(5); my $r = $n / 10 ** $k; ($r.fmt("%.{$k}f"), $r) }).list;
my @num-texts = (^80).map({ my $m = rnd(100000); my $e = rnd(41) - 20; ("{$m}e{$e}", +"{$m}e{$e}") }).list;
my @cpx-texts = (^60).map({ my ($a, $b) = rnd(201) - 100, rnd(100); ("{$a}+{$b}i", Complex.new($a, $b)) }).list;
my @all-texts = flat @int-texts, @rat-texts, @num-texts, @cpx-texts;
# Alone between angle brackets, a complex number or a fraction is a plain literal (<1+2i>, <1/2>), not an allomorph.
my @texts = flat @int-texts, @rat-texts, @num-texts;
sub allo-type($v) { $v ~~ Int ?? IntStr !! $v ~~ Rat ?? RatStr !! $v ~~ Num ?? NumStr !! ComplexStr }

law '<number> is the allomorph of its type',          @texts, -> $s, $v { EVAL("<$s>").WHAT === allo-type($v) };
law '<number> keeps the text as written',             @texts, -> $s, $v { same-str(EVAL("<$s>").Str, $s) };
law '<number> has the value of the literal',          @texts, -> $s, $v { same(EVAL("<$s>").Numeric, $v) };
law 'an allomorph is both its numeric type and a Str', @texts, -> $s, $v { my $a = EVAL("<$s>"); $a ~~ Str && $a ~~ $v.WHAT && $a ~~ Numeric };
law 'val(text) is the same allomorph as <text>',      @texts, -> $s, $v { alike(val($s), EVAL("<$s>")) };
law '<re+imi> alone is a Complex; among words, or in val, a ComplexStr', @cpx-texts, -> $s, $v {
    ('alone' => same(EVAL("<$s>"), $v), 'words' => alike(EVAL("<a $s>")[1], ComplexStr.new($v, $s)), 'val' => alike(val($s), ComplexStr.new($v, $s))) };
law '<n/d> alone is a Rat; among words, or in val, a RatStr', pairs-of((-99 .. 99).list, (1 .. 99).list, :n(150)), -> $n, $d {
    ('alone' => same(EVAL("<$n/$d>"), $n / $d), 'words' => alike(EVAL("<a $n/$d>")[1], RatStr.new($n / $d, "$n/$d")), 'val' => alike(val("$n/$d"), RatStr.new($n / $d, "$n/$d"))) };
law 'in a list of words each number is an allomorph and each word a Str', @all-texts, -> $s, $v {
    my @w := EVAL("<foo $s bar>");
    ('elems' => equal(+@w, 3), 'word' => str-is(@w[0], 'foo'), 'allomorph' => alike(@w[1], val($s)), 'last' => str-is(@w[2], 'bar')) };
law 'arithmetic on an allomorph gives the plain number', @all-texts, -> $s, $v { my $a = val($s); same($a + 0, $v + 0) && same(+$a, $v) };
law 'string operations on an allomorph use the text',  @all-texts, -> $s, $v { my $a = val($s);
    ('~' => str-is($a ~ '', $s), 'chars' => equal($a.chars, $s.chars), 'eq' => $a eq $s) };
law 'an allomorph equals its number by == and its text by eq', @all-texts, -> $s, $v { my $a = val($s); ?($a == $v) && ?($a eq $s) };
law 'T.new(number, text) has those two parts',        @all-texts, -> $s, $v { my $a = allo-type($v).new($v, $s);
    ('Numeric' => same($a.Numeric, $v), 'Str' => str-is($a.Str, $s), 'eqv' => alike($a, val($s))) };
law 'the text need not be the canonical one',         @int-texts, -> $s, $v { my $a = IntStr.new($v, 'forty-two');
    ('Int' => same($a.Int, $v), 'Str' => str-is($a.Str, 'forty-two'), 'sum' => same($a + 1, $v + 1)) };
law 'the coercer named after the type gives the plain value', @all-texts, -> $s, $v { my $a = val($s);
    ('Numeric' => $a.Numeric.WHAT === $v.WHAT, 'Str' => $a.Str.WHAT === Str) };
law '.raku of an allomorph EVALs back to it',         @all-texts, -> $s, $v { my $a = val($s); alike($a.raku.EVAL, $a) };
law 'an allomorph smartmatches its number and its text', @all-texts, -> $s, $v { my $a = val($s); ?($a ~~ $v) && ?($a ~~ $s) };
law 'allomorphs of the same number with different texts are not eqv', @int-texts, -> $s, $v {
    !(IntStr.new($v, $s) eqv IntStr.new($v, "0x" ~ $s)) && !(IntStr.new($v, $s) === IntStr.new($v, " $s")) };
law 'val of a word that is not a number is the word', words-domain(:n(100)).grep({ $_ ne any <Inf NaN e i> }).list, -> $w { str-is(val($w), $w) };
law 'radix and underscore forms are IntStr with the text kept', naturals(:n(60)), -> $n {
    my @t = '0x' ~ $n.base(16), '0b' ~ $n.base(2), '0o' ~ $n.base(8), ":16<{$n.base(16)}>";
    [&&] @t.map(-> $s { my $a = EVAL("<$s>"); $a ~~ IntStr && $a.Int == $n && $a.Str eq $s }) };
law '«number» is the allomorph that val gives',        @all-texts, -> $s, $v { alike(EVAL("«$s»"), val($s)) };
law '«$var» makes an allomorph of an interpolated number', @all-texts, -> $s, $v { alike(EVAL('«$s»'), val($s)) };
law 'a hash key from <...> is its text',               @all-texts, -> $s, $v { my %h; %h{val($s)} = 1; str-is(%h.keys[0], $s) };

table 'val', ('42', ' 42', '42 ', '4 2', '0x2A', '1_000', '1__0', '1e3', '1.5', '1/2', '1+2i', '1 + 2i', 'Inf', '-Inf', 'NaN', '+5', '-5', '−5', '', ' ',
    'abc', '12abc', '.5', '5.', '1e', '0b11', ':16<FF>', '١٢', '½', '1_0.5', '3i', '1e2i', '1/0', '0/0', 'e', 'i', 'pi', 'Inf+Infi', '1.5e0+2i'),
    -> $s { val($s) }, :format({ .raku });

done-laws;
