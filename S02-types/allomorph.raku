# Laws behind the allomorph parts of roast/S02-types/WHICH.t, num.t and capture.t: IntStr, RatStr, NumStr and ComplexStr
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints = flat small-ints(:max(20)), ints(:n(60));
my @rats = (^100).map({ (rnd(20001) - 10000) / 100 }).grep({ $_ != $_.Int }).list;
my @nums = (^80).map({ (rnd(2001) - 1000) / 8e0 * 10e0 ** (rnd(7) - 3) }).list;
# Each number with the text it is written as.
my @allo = |@ints.map({ ($_, ~$_, IntStr) }), |@rats.map({ ($_, ~$_, RatStr) }), |@nums.map({ ($_, $_.raku, NumStr) });
sub allo($n, $text) { $n ~~ Int ?? IntStr.new($n, $text) !! $n ~~ Rat ?? RatStr.new($n, $text) !! NumStr.new($n, $text) }

law '<…> and val make the allomorph of a number written as text', @allo, -> $n, $text, \type { use MONKEY-SEE-NO-EVAL; my $v = val($text); my $w = EVAL('<' ~ $text ~ '>');
    ('type' => $v.WHAT === type, 'quote words' => $w.WHAT === type, 'same' => $v eqv $w, 'eqv new' => $v eqv allo($n, $text)) };
law 'an allomorph is both: a number and a string',   @allo, -> $n, $text, \type { my $v = val($text);
    ('isa' => $v ~~ Str && $v ~~ $n.WHAT && $v ~~ Numeric && $v ~~ Allomorph, 'number' => same($v.Numeric, $n) && same(+$v, $n), 'string' => same($v.Str, $text) && same(~$v, $text),
     'narrow parts' => $v.Numeric.WHAT === $n.WHAT && $v.Str.WHAT === Str) };
law 'arithmetic uses the number, and gives a plain number', pairs-of(@allo, @ints.grep(*.abs < 1000)), -> $a, $k { my ($n, $text) = $a[0], $a[1]; my $v = val($text);
    same($v + $k, $n + $k) && same($v * $k, $n * $k) && same(-$v, -$n) && same($v.abs, $n.abs) && ($v + $k) !~~ Str && ($v == $n) && ($v <=> $k) === ($n <=> $k) };
law 'string operators use the text',                  @allo, -> $n, $text, \type { my $v = val($text);
    same-str($v ~ 'x', $text ~ 'x') && equal($v.chars, $text.chars) && ($v eq $text) && same-str($v.flip, $text.flip) && ($v ~ 'x') !~~ Numeric && ($v leg $text) === Same };
law 'an allomorph smart-matches its number and its text', @allo, -> $n, $text, \type { my $v = val($text); ($v ~~ $n) && ($v ~~ $text) && ($n ~~ $v) && !($v ~~ $text ~ 'x') && !($v ~~ $n + 1) };
law 'an allomorph is accepted where either type is asked for', @allo, -> $n, $text, \type { my $v = val($text); my sub s(Str $x) { 1 }; my sub n(Numeric $x) { 1 }; my multi m(Str $x) { 'Str' }; my multi m(Int $x) { 'Int' }; my multi m(Rat $x) { 'Rat' }; my multi m(Num $x) { 'Num' };
    s($v) && n($v) && (try m($n)) eq $n.^name && !(try { m($v) }).defined };
law 'the text is kept as written: leading zeros, a sign, an exponent', (|@ints.grep(*.abs < 10 ** 15).map({ ('00' ~ .abs, .abs) }), |(1 .. 40).map({ ('+' ~ $_, $_) }), |(1 .. 40).map({ ($_ ~ 'e0', $_.Num) }),
        |(1 .. 40).map({ ("$_.50", $_ + 0.5) }), |(1 .. 20).map({ ('0x' ~ .base(16), $_) }), |(1 .. 20).map({ ('1_' ~ $_ ~ '0', "1{$_}0".Int) })), -> $text, $n {
    my $v = val($text); same($v.Numeric, $n) && same($v.Str, $text) && $v ~~ Allomorph };
law 'text that is not a number stays a plain Str',    words-domain(:n(60)).grep({ !(try +$_).defined }).list, -> $w { use MONKEY-SEE-NO-EVAL; val($w).WHAT === Str && EVAL('<' ~ $w ~ '>').WHAT === Str && same-str(val($w), $w) };
law 'two allomorphs are eqv and === only with the same number and text', pairs-of(@allo, @allo), -> $a, $b { my ($v, $w) = val($a[1]), val($b[1]);
    ($v eqv $w) === ($a[1] eq $b[1]) && ($v === $w) === ($a[1] eq $b[1]) && ($v.WHICH eq $w.WHICH) === ($a[1] eq $b[1]) && !($v === $a[0]) && !($v === $a[1]) && !($v eqv $a[0]) };
law 'the same number written two ways: == but not eqv', (1 .. 60).list, -> $k { my ($a, $b) = val(~$k), val('0' ~ $k); ($a == $b) && !($a eqv $b) && !($a === $b) && ($a ne $b) && $a.WHICH ne $b.WHICH };
law 'in a Set or as an object-hash key an allomorph is neither its number nor its text', @allo, -> $n, $text, \type { my $v = val($text); my $s = set($v);
    $s{$v} && !$s{$n} && !$s{$text} && set($v, $n, $text).elems == 3 && set($v, val($text)).elems == 1 };
law 'as a plain hash key an allomorph is its text',   @allo, -> $n, $text, \type { my %h = val($text) => 1; %h{$text} == 1 && %h.keys[0].WHAT === Str };
law 'allomorph.raku round trips; gist is the text',   @allo, -> $n, $text, \type { use MONKEY-SEE-NO-EVAL; my $v = val($text); EVAL($v.raku) eqv $v && same-str($v.gist, $text) && EVAL($v.raku).WHAT === type };
law 'sorting allomorphs: cmp goes by number, then text', pairs-of(@allo, @allo), -> $a, $b { my ($v, $w) = val($a[1]), val($b[1]);
    ($v cmp $w) === (($a[0] cmp $b[0]) || ($a[1] cmp $b[1])) && ($v <=> $w) === ($a[0] <=> $b[0]) && ($v leg $w) === ($a[1] leg $b[1]) };
law 'a ComplexStr is a Complex and a Str',            pairs-of((-9 .. 9).list, (1 .. 9).list), -> $re, $im { my $text = "$re+{$im}i"; my $v = val($text);
    $v.WHAT === ComplexStr && $v ~~ Complex && $v ~~ Str && $v == Complex.new($re, $im) && same-str(~$v, $text) && $v.re == $re && $v.im == $im };
law 'Int, Rat and Num of an allomorph are plain',     @allo, -> $n, $text, \type { my $v = val($text); $v.Numeric.WHAT === $n.WHAT && ($n !~~ Int || $v.Int.WHAT === Int && $v.Int == $n) && $v.Str.WHAT === Str && $v.Bool === ?$n && $v.Real.WHAT === $n.WHAT };

table 'val', ('1', '01', '+1', '-0', '1.0', '1.', '.5', '1e3', '1E3', '0x1F', '0b101', '0o17', '1_000', '1/2', '-1/2', '1+2i', 'Inf', '-Inf', 'NaN', ' 1', '1 ', '', 'abc', '1a', '½', '１２', '1e', '1__0', ':16<FF>', '3.14e-2', '−5', '1,5'),
    -> $s { my $v = val($s); $v.^name ~ ' ' ~ $v.raku };

done-laws;
