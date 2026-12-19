# Laws behind roast/S32-str/parse-base.t, val.t and uniparse.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @int = ints(:n(100));
my @nat = @int.map(*.abs).list;
my @radix = (2 .. 36).list;
sub thrown(&code) { my $r = try code(); $! // ($r ~~ Failure ?? $r.exception !! Nil) }

# parse-base
law 'parse-base undoes base',                pairs-of(@int, @radix), -> $n, $b { same($n.base($b).parse-base($b), $n) };
law 'the digits may be in either case',      pairs-of(@nat, @radix), -> $n, $b { same($n.base($b).lc.parse-base($b), $n) };
law 'the sub parse-base agrees with the method', pairs-of(@int, @radix), -> $n, $b { same(parse-base($n.base($b), $b), $n) };
law 'base undoes parse-base',                pairs-of(@nat, @radix), -> $n, $b { my $t = $n.base($b); same-str($t.parse-base($b).base($b), $t) };
law 'a sign: +, - or U+2212',                pairs-of(@nat, @radix), -> $n, $b { my $t = $n.base($b);
    ('+' => same("+$t".parse-base($b), $n), '-' => same("-$t".parse-base($b), -$n), 'U+2212' => same("\x[2212]$t".parse-base($b), -$n)) };
law 'parse-base is the digits weighed by powers of the radix', pairs-of(@nat, @radix), -> $n, $b { my @d = $n.base($b).comb;
    equal($n.base($b).parse-base($b), [+] @d.reverse.kv.map(-> $i, $c { $c.parse-base(36) * $b ** $i })) };
law 'leading zeros change nothing',          pairs-of(@nat, @radix), -> $n, $b { same(('000' ~ $n.base($b)).parse-base($b), $n) };
law 'parse-base in radix 10 is the number the string holds', @nat, -> $n { same((~$n).parse-base(10), $n) && same((~$n).parse-base(10), +(~$n)) };
law 'parse-base agrees with the radix literal', pairs-of(@nat, @radix), -> $n, $b { same($n.base($b).parse-base($b), +":{$b}<{$n.base($b)}>") };
law 'a fraction in a radix is exact',        triples-of(@nat.grep(* < 2 ** 40), (1 .. 12), (2, 4, 8, 16, 32)), -> $n, $k, $b { my $r = $n / $b ** $k;
    my $t = $r.base($b); $r.denominator == 1 || equal($t.parse-base($b), $r) && $t.parse-base($b) ~~ Rat };
law 'a fraction without a whole part',       pairs-of((1 .. 999), (2, 10, 16)), -> $n, $b { my $d = $n.base($b);
    ('plain' => equal(".$d".parse-base($b), $n / $b ** $d.chars), 'minus' => equal("-.$d".parse-base($b), -$n / $b ** $d.chars),
     'zero' => equal("0.$d".parse-base($b), ".$d".parse-base($b))) };
law 'a radix outside 2..36 throws X::Syntax::Number::RadixOutOfRange', pairs-of(@nat, (0, 1, 37, 42, -2, 100)), -> $n, $b {
    thrown({ (~$n).parse-base($b) }) ~~ X::Syntax::Number::RadixOutOfRange };
law 'a digit the radix does not have throws X::Str::Numeric, and says where', pairs-of(@nat, (2 .. 35)), -> $n, $b { my $t = $n.base($b);
    my $bad = $b.base(36); my $e = thrown({ ($t ~ $bad ~ '0').parse-base($b) });
    $e ~~ X::Str::Numeric && equal($e.pos, $t.chars) };
law 'the empty string and a string of no digits throw X::Str::Numeric', pairs-of(('', ' ', '#', '-', '.', '+'), @radix), -> $t, $b {
    thrown({ $t.parse-base($b) }) ~~ X::Str::Numeric };
law 'a point needs digits after it',         pairs-of(@nat, @radix), -> $n, $b {
    thrown({ ($n.base($b) ~ '.').parse-base($b) }) ~~ X::Str::Numeric };
law 'digits of any script count',            pairs-of(@nat.grep(* < 10 ** 15), (0x660, 0x6F0, 0x966, 0xFF10, 0xE50)), -> $n, $zero {
    same((~$n).comb.map({ ($zero + $_).chr }).join.parse-base(10), $n) };

# val
law 'val of an Int string is an IntStr with both',  @int, -> $n { my $v = val(~$n);
    ('type' => $v.WHAT === IntStr, 'Int' => same($v.Int, $n), 'Str' => same($v.Str, ~$n), 'Numeric' => same($v.Numeric, $n),
     'is both' => $v ~~ Int && $v ~~ Str, '==' => $v == $n, 'eq' => $v eq ~$n) };
law 'val of a decimal string is a RatStr',   pairs-of(@int.grep(*.abs < 10 ** 12), (1 .. 5)), -> $n, $d {
    my $t = ($n < 0 ?? '-' !! '') ~ ($n.abs div 10 ** $d) ~ '.' ~ sprintf('%0*d', $d, $n.abs mod 10 ** $d); my $v = val($t);
    ('type' => $v.WHAT === RatStr, 'value' => equal($v.Rat, $n / 10 ** $d), 'Numeric' => $v.Numeric.WHAT === Rat, 'Str' => same($v.Str, $t)) };
law 'val of a string with an exponent is a NumStr', pairs-of((-999 .. 999), (-20 .. 20)), -> $m, $e { my $t = "{$m}e{$e}"; my $v = val($t);
    ('type' => $v.WHAT === NumStr, 'value' => same($v.Num, +$t), 'Str' => same($v.Str, $t)) };
law 'val of a complex string is a ComplexStr', pairs-of((-50 .. 50), (0 .. 50)), -> $a, $b { my $t = "{$a}+{$b}i"; my $v = val($t);
    ('type' => $v.WHAT === ComplexStr, 'value' => same($v.Complex, Complex.new($a, $b)), 'Str' => same($v.Str, $t)) };
law 'val of a fraction is a RatStr',         pairs-of(@int.grep(*.abs < 2 ** 60), (1 .. 99)), -> $n, $d { my $v = val("$n/$d");
    $v.WHAT === RatStr && equal($v.Numeric, $n / $d) && same($v.Str, "$n/$d") };
law 'val of what is not a number is the Str itself', (flat words-domain(:n(60)).grep({ $_ ne 'Inf' | 'NaN' | 'e' | 'i' }), '1x', '0x', '1__2', '1 2', 'a1', '--1', '1e', '1.2.3', '1+i', '1 +2i', '1+2', '2i+1'), -> $x {
    my $v = val($x); $v.WHAT === Str && same($v, $x) };
law 'val agrees with prefix +: an allomorph where + gives a number, the Str where it fails', (flat @int.head(30).map(~*), '1.5', '1e3', '0x1F', '0b101', '0o17', ':16<FF>', ' 42 ', '+7', '-7', '1_000', '',
        'abc', '1x', '12abc', '1__0', '0b2', '3/4', '1+2i', 'Inf', '-Inf', '1e', '.5', '5.'), -> $x {
    my $n = +$x; my $v = val($x);
    $n ~~ Failure ?? do { $n.so; $v.WHAT === Str } !! ($v ~~ Numeric && $v ~~ Str && $v.Numeric === $n && $v.Str eq $x) };
law 'the radix prefixes in val',             @nat, -> $n {
    ('0x' => same(val('0x' ~ $n.base(16)).Int, $n), '0o' => same(val('0o' ~ $n.base(8)).Int, $n), '0b' => same(val('0b' ~ $n.base(2)).Int, $n),
     '0d' => same(val('0d' ~ $n).Int, $n), ':16' => same(val(":16<{$n.base(16)}>").Int, $n), 'type' => val('0x' ~ $n.base(16)).WHAT === IntStr) };
law 'white space around the number is kept in the Str and not in the number', @int, -> $n { my $v = val("  $n ");
    $v.WHAT === IntStr && same($v.Int, $n) && same($v.Str, "  $n ") };
law 'a word in angle brackets is val of the word', @int.grep(*.abs < 10 ** 30).list, -> $n {
    my $v = "<$n>".EVAL; $v.WHAT === IntStr && same($v.Int, $n) && same($v.Str, ~$n) && alike($v, val(~$n)) };
law 'an allomorph is equal to another with the same number and string', @int, -> $n {
    alike(val(~$n), IntStr.new($n, ~$n)) && val(~$n) === IntStr.new($n, ~$n) && !(val("0$n") eqv val(~$n)) };

# uniparse
my @named = flat 0x21 .. 0x7E, 0xA1 .. 0xFF, 0x391 .. 0x3A1, 0x410 .. 0x44F, 0x2660 .. 0x2667, 0x1F600 .. 0x1F60A, 0x7;
law 'uniparse undoes uniname',               @named.grep({ uniname($_) !~~ /^ '<'/ }).list, -> $c {
    same-str(uniparse(uniname($c)), $c.chr) && same-str(uniname($c).uniparse, $c.chr) };
law 'uniparse of names with commas is the characters in a row', lists-of(@named.grep({ uniname($_) !~~ /^ '<'/ }), :n(100), :max(5)), -> @l {
    ('plain' => same-str(@l.map({ uniname($_) }).join(', ').uniparse, @l.chrs), 'tight' => same-str(@l.map({ uniname($_) }).join(',').uniparse, @l.chrs),
     'spaced' => same-str((' ' ~ @l.map({ uniname($_) }).join('  ,  ') ~ '  ').uniparse, @l.chrs)) };
law 'uniparse of the empty string is the empty string', ('', ' ', '   '), -> $x { same-str($x.uniparse, '') };
law 'a name that does not exist is a Failure of X::Str::InvalidCharName', pairs-of(('MEOWS', 'NO SUCH NAME', 'LATIN SMALL LETTER QQ'), ('', 'BELL, ', 'DIGIT ONE, ')), -> $bad, $good {
    ('alone' => thrown({ $bad.uniparse.sink }) ~~ X::Str::InvalidCharName, 'after' => thrown({ ($good ~ $bad).uniparse.sink }) ~~ X::Str::InvalidCharName,
     'before' => thrown({ ("$bad, BELL").uniparse.sink }) ~~ X::Str::InvalidCharName) };
law 'uniparse is what \c[...] gives',        (0x41 .. 0x5A), -> $c { same-str(uniname($c).uniparse, ('"\c[' ~ uniname($c) ~ ']"').EVAL) };

table 'parse-base', pairs-of(('0', '10', 'FF', 'ff', 'z', 'Z', '1.1', '-1.1', '.1', '1.', '1_0', ' 1', '1 ', '', '-', '+1', '１２', '1e1', '0x10', '10.01', '1..1'), (2, 8, 10, 16, 36), :n(150)),
    -> $t, $b { $t.parse-base($b) };
table 'val', ('', ' ', '0', '000', '0_0', '42', '4_2', ':10<42>', ':16<2a>', ':2<101010>', '2*10**3', '0b111', '0o111', '0d111', '0x111', '0x_1', '1.', '.1', '1.0', '1_1.1_1', '-1.5', '+1.5',
    '1e3', '1E3', '1e-3', '1_0e1_0', 'Inf', '-Inf', '+Inf', 'NaN', '1/2', '-1/2', '1/0', '0x10/0x20', '1+2i', '1-2i', '1e0+2e0i', '-1.5-2.5i', '1+Infi', 'i', '1i', '1+i', '1 +2i',
    'abc', '1a', '１２', '−1', '1__1', '_1', '1_', '0x', '0b2', '1e', '1/2/3', '1.5/2', '３.１４'), -> $x { val($x) };

done-laws;
