# Laws behind roast/S32-str/sprintf.t, sprintf-a.t, -b, -c, -d, -e, -f, -o, -s, -u and -x: every set of flags with every kind of size,
# against a model of printf worked out with whole numbers.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Puts a body to its width: - to the left, 0 with zeros after the sign and the prefix, otherwise spaces before.
sub fitted($sign, $prefix, $body, $flags, $width, :$zeros = True) {
    my $n = $sign.chars + $prefix.chars + $body.chars; my $pad = ($width - $n) max 0;
    $flags.contains('-') ?? $sign ~ $prefix ~ $body ~ ' ' x $pad !! $flags.contains('0') && $zeros ?? $sign ~ $prefix ~ '0' x $pad ~ $body !! ' ' x $pad ~ $sign ~ $prefix ~ $body
}
sub sign-of($minus, $flags) { $minus ?? '-' !! $flags.contains('+') ?? '+' !! $flags.contains(' ') ?? ' ' !! '' }
# The nearest whole number to a Rat, halves to the even one.
sub nearest($r) { my $f = $r.floor; my $d = $r - $f; $d > 1/2 || $d == 1/2 && $f % 2 ?? $f + 1 !! $f }
# |x| with so many decimals, with no exponent.
sub fixed($abs, $p, $point) { my $n = nearest($abs * 10 ** $p); my $t = ~$n; $t = '0' x ($p + 1 - $t.chars) ~ $t if $t.chars <= $p; $p ?? $t.substr(0, $t.chars - $p) ~ '.' ~ $t.substr($t.chars - $p) !! $t ~ ($point ?? '.' !! '') }
# |x| as one digit, so many decimals, and the power of ten.
sub power($abs) { return 0 if $abs == 0; my $e = 0; my $a = $abs; while $a >= 10 { $a /= 10; $e++ }; while $a < 1 { $a *= 10; $e-- }; $e }
sub scientific($abs, $p, $point) { my $e = power($abs); my $n = nearest($e >= 0 ?? $abs * 10 ** $p / 10 ** $e !! $abs * 10 ** ($p - $e)); if $n >= 10 ** ($p + 1) { $e++; $n = $n div 10 }; my $t = '0' x ($p + 1 - (~$n).chars) ~ $n;
    $t.substr(0, 1) ~ ($p || $point ?? '.' !! '') ~ $t.substr(1) ~ 'e' ~ ($e < 0 ?? '-' !! '+') ~ ($e.abs < 10 ?? '0' !! '') ~ $e.abs }
# The shorter of the two, by the rule of C: so many digits that count, and no zeros at the end.
sub general($abs, $P) { my $p = $P max 1; my $s = scientific($abs, $p - 1, False); my $e = $s.substr($s.index('e') + 1).Int; my &cut = { .contains('.') ?? .subst(/0+$/, '').subst(/'.'$/, '') !! $_ };
    -4 <= $e < $p ?? cut(fixed($abs, $p - 1 - $e, False)) !! cut($s.substr(0, $s.index('e'))) ~ $s.substr($s.index('e')) }

# Every set of flags, in one order chosen by the generator: the order must not matter.
my @sets = ('', '+', ' ', '-', '0').combinations.map(*.join).unique.List;
my @orders = @sets.map(-> $s { my @c = $s.comb; my $t = ''; while @c { $t ~= @c.splice(rnd(+@c), 1)[0] }; $t }).List;
my @flags = (|@sets, |@orders).unique.List;
# A size: the text in the directive, the width, the precision (-1: none), and the arguments that a * takes.
my @sizes = ('', 0, -1, ()), ('2', 2, -1, ()), ('8', 8, -1, ()), ('20', 20, -1, ()), ('.0', 0, 0, ()), ('.2', 0, 2, ()), ('.1', 0, 1, ()), ('8.2', 8, 2, ()), ('5.3', 5, 3, ()), ('2.4', 2, 4, ()), ('20.2', 20, 2, ()), ('8.0', 8, 0, ()),
    ('*', 8, -1, (8,)), ('.*', 0, 0, (0,)), ('.*', 0, 2, (2,)), ('.*', 0, 3, (3,)), ('8.*', 8, 2, (2,)), ('5.*', 5, 3, (3,)), ('2.*', 2, 4, (4,)), ('*.*', 12, 3, (12, 3));
my @open = @sizes.grep({ .[2] < 0 }).List; my @exact = @sizes.grep({ .[2] >= 0 }).List;
sub asked(@values, :$n = 5) { (@flags X @sizes).map(-> ($f, $s) { |(^$n).map({ ($f, $s, one-of(@values)) }).eager }).eager.List }

my @whole = 0, 1, 4, -4, 314, -314, 42, -42, 255, -1, 2 ** 64, -(2 ** 70), 453973694165307953197296969697410619233826;
sub as-d($f, $s, $v) { my ($t, $w, $p, @star) = |$s.head(3), |$s[3]; my $body = $p == 0 && $v == 0 ?? '' !! ~$v.abs; $body = '0' x ($p - $body.chars) ~ $body if $p > $body.chars;
    my $want = fitted(sign-of($v < 0, $f), '', $body, $f, $w, :zeros($p < 0)); same-str(sprintf(('%' ~ $f ~ $t ~ 'd'), |@star, $v), $want) && same-str(sprintf(('%' ~ $f ~ $t ~ 'i'), |@star, $v), $want) }
law '%d and %i with every set of flags and size', asked(@whole, :n(2)).grep({ .[1][2] < 0 || 0 <= .[2] < 2 ** 63 || .[2] < -99 && .[1][2] < 4 && .[2] > -(2 ** 63) }).List, &as-d;
law '%u with every set of flags and width: there is no sign to show', (@flags X @open X (0, 1, 314, 22.01, 42.6, 2 ** 64)).List, -> $f, $s, $v { same-str(sprintf(('%' ~ $f ~ $s[0] ~ 'u'), |$s[3], $v), fitted('', '', ~$v.Int, $f, $s[1])) };
# 0 with a precision pads with zeros from 6.e on only.
law '%s with every set of flags and size: the first characters of the string, put to the width', asked(('', 'Foo', '🦋🦋🦋', 'é𝄞x', 'a b'), :n(1)).grep({ !.[0].contains('0') || .[0].contains('-') || .[1][2] < 0 }).List, -> $f, $s, $v { my ($t, $w, $p, @star) = |$s.head(3), |$s[3]; same-str(sprintf(('%' ~ $f ~ $t ~ 's'), |@star, $v), fitted('', '', $p < 0 ?? $v !! $v.substr(0, $p), $f, $w)) };
law '%c with every set of flags and width is chr, put to the width', (@flags X @open X (0, 65, 129419, 0xE9)).List, -> $f, $s, $v { same-str(sprintf(('%' ~ $f ~ $s[0] ~ 'c'), |$s[3], $v), fitted('', '', $v.chr, $f, $s[1])) };
law 'a # before %s, %c, %u, %d changes nothing', triples-of(@flags, ('', '3', '8'), <s c u d>), -> $f, $w, $d { my $v = $d eq 's' ?? 'Foo' !! 65; same-str(sprintf(('%#' ~ $f ~ $w ~ $d), $v), sprintf(('%' ~ $f ~ $w ~ $d), $v)) && same-str(sprintf(('%' ~ $f ~ '#' ~ $w ~ $d), $v), sprintf(('%' ~ $f ~ $w ~ $d), $v)) };

# Numbers in base 2, 8 and 16 with a prefix
my %base = b => 2, B => 2, o => 8, x => 16, X => 16; my %mark = b => '0b', B => '0B', o => '0', x => '0x', X => '0X';
# (with %o and %x the prefix and the zeros come after the sign of a number below zero, and the zeros after the prefix, from 6.e on only)
law '%b, %B, %o, %x and %X with one flag, width and zeros: the sign, the prefix, the digits', (<b B o x X> X ('', '-', '0') X (False, True) X (0, 2, 8, 64) X @whole).grep({ !(.[0] ne 'b' | 'B' && (.[4] < 0 && (.[2] || .[1] eq '0') || .[2] && .[1] eq '0' && .[3])) }).List, -> $d, $f, $mark, $w, $v { my $digits = $v.abs.base(%base{$d}); $digits .= lc if $d eq 'x';
    same-str(sprintf('%' ~ ($mark ?? '#' !! '') ~ $f ~ ($w || '') ~ $d, $v), fitted($v < 0 ?? '-' !! '', $mark && $v ?? %mark{$d} !! '', $digits, $f, $w)) };
law 'their precision is the least number of digits, and zero with none is empty', (<b B o x X> X @exact X (0, 1, 4, 314, 2 ** 64)).List, -> $d, $s, $v { my ($t, $w, $p, @star) = |$s.head(3), |$s[3]; my $digits = $p == 0 && $v == 0 ?? '' !! $v.base(%base{$d}); $digits .= lc if $d eq 'x'; $digits = '0' x ($p - $digits.chars) ~ $digits if $p > $digits.chars;
    same-str(sprintf(('%' ~ $t ~ $d), |@star, $v), fitted('', '', $digits, '', $w)) && same-str(sprintf(('%-' ~ $t ~ $d), |@star, $v), fitted('', '', $digits, '-', $w)) };
law 'an integer directive takes the whole part of any number, however big, and then its width', (<d i u b B o x X> X ('', '4', '04', '-12', '012') X (22.01, 42.6, 0.99, 453973694165307953197296969697410619233826 + .1, (453973694165307953197296969697410619233826 + .1).FatRat, 1234.5e0)).List, -> $d, $f, $v { same-str(sprintf(('%' ~ $f ~ $d), $v), sprintf(('%' ~ $f ~ $d), $v.truncate)) && ($d eq 'u' || same-str(sprintf(('%' ~ $f ~ $d), -$v), sprintf(('%' ~ $f ~ $d), -($v.truncate)))) };
law '%X of a number is %x of it in capitals, below zero too', pairs-of(ints(:n(60)), ('', '#', '0', '012', '#20', '-9')), -> $n, $f { same-str(sprintf(('%' ~ $f ~ 'X'), $n), sprintf(('%' ~ $f ~ 'x'), $n).uc) && same-str(sprintf("%X", -$n.abs), $n ?? '-' ~ $n.abs.base(16) !! '0') };

# Floating point, and the # that keeps the point (with the precision 0 it does so from 6.e on only). Rats and Nums that are exact, so that the model and the machine round the same number.
my @real = 0, 27.1, -2.71, 3.1415, -3.1415, 0.51, 1.53, -2.53, 1234.5678, 100, 0.001, -0.06127, 1/3, 12345.678;
# With both - and 0 the zeros are to be ignored; %e, %f and %g do so from 6.e on only.
sub one-fill($t) { !($t[0].contains('-') && $t[0].contains('0')) }
sub exactly($v) { $v ~~ Num ?? $v.FatRat(0) !! $v.FatRat }
law '%f and %F with every set of flags and size, a # or none', asked(@real, :n(1)).grep(&one-fill).List, -> $f, $s, $v { my ($t, $w, $p, @star) = |$s.head(3), |$s[3]; my $want = fitted(sign-of($v < 0, $f), '', fixed(exactly($v).abs, $p < 0 ?? 6 !! $p, False), $f, $w); my $point = fitted(sign-of($v < 0, $f), '', fixed(exactly($v).abs, $p < 0 ?? 6 !! $p, True), $f, $w);
    ('f' => same-str(sprintf(('%' ~ $f ~ $t ~ 'f'), |@star, $v), $want), 'F' => same-str(sprintf(('%' ~ $f ~ $t ~ 'F'), |@star, $v), $want), '#f' => $p == 0 || same-str(sprintf(('%#' ~ $f ~ $t ~ 'f'), |@star, $v), $point)) };
law '%e and %E with every set of flags and size, a # or none', asked(@real, :n(1)).grep(&one-fill).List, -> $f, $s, $v { my ($t, $w, $p, @star) = |$s.head(3), |$s[3]; my $want = fitted(sign-of($v < 0, $f), '', scientific(exactly($v).abs, $p < 0 ?? 6 !! $p, False), $f, $w); my $point = fitted(sign-of($v < 0, $f), '', scientific(exactly($v).abs, $p < 0 ?? 6 !! $p, True), $f, $w);
    ('e' => same-str(sprintf(('%' ~ $f ~ $t ~ 'e'), |@star, $v), $want), 'E' => same-str(sprintf(('%' ~ $f ~ $t ~ 'E'), |@star, $v), $want.uc), '#e' => $p == 0 || same-str(sprintf(('%#' ~ $f ~ $t ~ 'e'), |@star, $v), $point)) };
# The value 0 and the precision 0 are in the last law.
my @wide = 3.1415, -3.1415, 3.14159e30, -3.14159e30, 3.14159e-30, -3.14159e-30, 0, 1, 123456, 1234567, 0.00001234, 2.718281828459, 100000, 2.6e15, 0.5;
law '%g and %G: so many digits that count, the e form below 0.0001 and from the precision up', asked(@wide, :n(1)).grep({ .[2] != 0 && .[1][2] != 0 || .[1][2] < 0 }).grep(&one-fill).List, -> $f, $s, $v { my ($t, $w, $p, @star) = |$s.head(3), |$s[3]; my $want = fitted(sign-of($v < 0, $f), '', general(exactly($v).abs, $p < 0 ?? 6 !! $p), $f, $w);
    ('g' => same-str(sprintf(('%' ~ $f ~ $t ~ 'g'), |@star, $v), $want), 'G' => same-str(sprintf(('%' ~ $f ~ $t ~ 'G'), |@star, $v).uc, $want.uc)) };
law 'with no precision it is six', (|@wide, |@real), -> $v { ('e' => same-str(sprintf('%e', $v), sprintf('%.6e', $v)), 'E' => same-str(sprintf('%E', $v), sprintf('%.6E', $v)), 'f' => same-str(sprintf('%f', $v), sprintf('%.6f', $v)), 'g' => same-str(sprintf('%g', $v), sprintf('%.6g', $v)), 'G' => same-str(sprintf('%G', $v), sprintf('%.6G', $v))) };
law '%.Nf of a Num is within half a unit of its last digit, and + and a space show the sign', pairs-of((pi, -pi, e, |tame-nums(:n(60)), |tame-nums(:n(30)).map(-*)), (1 .. 8)), -> $x, $p { my $t = sprintf(('%.' ~ $p ~ 'f'), $x); my $sign = $x < 0 ?? '' !! '+';
    ('shape' => ?($t ~~ /^ '-'? \d+ '.' \d ** {$p} $/), 'close' => ($t.Rat - $x.Rat(1e-15)).abs <= 1 / (2 * 10 ** $p) + 1e-9, '+' => same-str(sprintf(('%+.' ~ $p ~ 'f'), $x), $sign ~ $t), 'space' => same-str(sprintf(('% .' ~ $p ~ 'f'), $x), $sign.trans('+' => ' ') ~ $t)) };
law '%.Nf of a Rat with few decimals is the Rat and then zeros', pairs-of((1.115, 0.1, 2.675, 1234.5, -7.25, 0.000123), (10, 20, 50, 80)), -> $r, $p { my $t = ~$r; same-str(sprintf(('%.' ~ $p ~ 'f'), $r), $t ~ '0' x ($p - ($t.chars - $t.index('.') - 1))) };

# Inf and NaN are words: they take a sign and a width, and no zeros.
law 'Inf, -Inf and NaN in %e, %f, %g: the word, its sign, its width', (<e E f g G> X ('', '+', ' ', '-') X ('', '6', '12', '12.5') X (Inf, -Inf, NaN)).List, -> $d, $f, $w, $v { my $word = $v === NaN ?? 'NaN' !! 'Inf'; my $sign = $v === NaN ?? '' !! sign-of($v < 0, $f); my $want = fitted($sign, '', $word, $f, $w.split('.')[0].Int);
    $v === NaN && $f ~~ '+' | ' ' || same-str(sprintf(('%' ~ $f ~ $w ~ $d), $v).lc, $want.lc) };
law '%s of Inf, -Inf and NaN is the string', (Inf, -Inf, NaN, -NaN), -> $v { my $t = $v === NaN ?? 'NaN' !! $v < 0 ?? '-Inf' !! 'Inf'; same-str(sprintf('%s', $v), $t) && same-str(sprintf('%6s|%-6s', $v, $v), ' ' x (6 - $t.chars) ~ $t ~ '|' ~ $t ~ ' ' x (6 - $t.chars)) };

# What is refused
law 'a letter that is no directive is refused, and the exception names it', <n p q r t w y z A k v>.grep(* ne 'A').List, -> $d { my $e = exception-of({ sprintf(('%' ~ $d), 1234) }); $e ~~ X::Str::Sprintf::Directives::Unsupported && $e.directive eq $d && $e.sequence.contains(('%' ~ $d)) && throws-a({ sprintf("a%5$d", 0) }, X::Str::Sprintf::Directives::Unsupported) };
law 'the wrong number of arguments is refused, and the exception counts them', (('D6.2', 0, 1), ('%d-%s', 2, 1), ('%d-%s', 2, 0), ('%s', 1, 2), ('%d %d %d', 3, 5), ('foo%%', 0, 1), ('%*d', 2, 1)), -> $f, $used, $have { my @a = (1 .. $have).List; my $e = exception-of({ sprintf($f, |@a) });
    $e ~~ X::Str::Sprintf::Directives::Count && equal($e.args-used, $used) && equal($e.args-have, $have) };

# %a: the bits of a double
sub hexed($v, $p) { my $x = $v.Num; return ($p > 0 ?? '0.' ~ '0' x $p !! '0', 0) if $x == 0; my $r = $x.abs.FatRat(0); my $e = 0; while $r >= 2 { $r /= 2; $e++ }; while $r < 1 { $r *= 2; $e-- }; my $k = $p < 0 ?? 13 !! $p; my $n = nearest($r * 16 ** $k); my $t = $n.base(16).lc; $t = '0' x ($k + 1 - $t.chars) ~ $t if $t.chars <= $k; my ($h, $rest) = $t.substr(0, $t.chars - $k), $t.substr($t.chars - $k); $rest .= subst(/0+$/, '') if $p < 0; ($h ~ ($rest ?? ".$rest" !! ''), $e) }
law '%a is the double in hexadecimal: 0x, the mantissa, p and the power of two', (27.1, -2.71, 1, 0.5, -1024, 0.1, 3.14159), -> $v { my ($m, $e) = hexed($v, -1).list; my $want = ($v < 0 ?? '-' !! '') ~ "0x{$m}p" ~ ($e < 0 ?? '' !! '+') ~ $e; same-str(sprintf('%a', $v), $want) && same-str(sprintf('%A', $v), $want.uc) };
law 'a precision is the least number of digits of %d, below zero and beyond a machine word too', (@flags X @exact X (-1, -4, -42, 2 ** 64, -(2 ** 70))).List, &as-d;
law 'a mantissa that rounds up to ten is one, with the next power', ((999.9996, '%.2e', '1.00e+03'), (9.96, '%.1e', '1.0e+01'), (-99.99, '%.0e', '-1e+02'), (0.0999, '%.1e', '1.0e-01'), (9.9999e20, '%.3e', '1.000e+21'), (999.9996, '%.3g', '1e+03'), (99.96, '%.3g', '100'), (1e15, '%.1g', '1e+15')), -> $v, $f, $want { same-str(sprintf($f, $v), $want) };
law '%g of 0 is 0, whatever the precision, and the precision 0 counts as 1', (^6), -> $p { so(@wide.grep(* != 0).map({ sprintf('%.0g', $_) eq sprintf('%.1g', $_) }).all) && same-str(sprintf(('%.' ~ $p ~ 'g'), 0), '0') && same-str(sprintf(('%.' ~ $p ~ 'G'), 0), '0') };
law '%g has no exponent from 0.0001 up, also with few digits', ((0.0001, '%.2g', '0.0001'), (0.0001234, '%.3g', '0.000123'), (0.0001, '%g', '0.0001'), (0.00001234, '%.3g', '1.23e-05'), (-0.0002, '%8.1g', ' -0.0002')), -> $v, $f, $want { same-str(sprintf($f, $v), $want) };
law '%G writes its exponent with a capital E', (0.00001234, 3.14159e30, -3.14159e-30, 1e15, 1234567), -> $v { same-str(sprintf('%G', $v), sprintf('%g', $v).uc) && same-str(sprintf('%.3G', $v), sprintf('%.3g', $v).uc) };
# With no precision a # shows the point of a number that needs none.
law '%a and %A with every set of flags and size: the zeros go between the 0x and the digits, which are rounded to the precision, halves to the even one', asked((0, 27.1, -2.71, 0.1, -1024, 1.5), :n(1)), -> $f, $s, $v { my ($t, $w, $p, @star) = |$s.head(3), |$s[3]; my ($m, $e) = hexed($v, $p).list; my &want = -> $m { fitted(sign-of($v < 0, $f), '0x', $m ~ 'p' ~ ($e < 0 ?? '' !! '+') ~ $e, $f, $w) };
    ('a' => same-str(sprintf(('%' ~ $f ~ $t ~ 'a'), |@star, $v), want($m)), 'A' => same-str(sprintf(('%' ~ $f ~ $t ~ 'A'), |@star, $v), want($m).uc), '#a' => $p >= 0 || same-str(sprintf(('%#' ~ $f ~ $t ~ 'a'), |@star, $v), want($m.contains('.') ?? $m !! "$m."))) };
# (a + or a space before %b, %o or %x is ignored from 6.e on only)
law '%b, %o and %x with -, 0 and # together, in any order: - wins over 0, and the prefix is there unless the number is 0', (('-0', '0-', '-#', '#-', '-#0', '0#-', '#0-') X ('', '2', '8', '20') X <b B x X> X (0, 1, 4, 255)).List, -> $f, $w, $d, $v { my $t = $v.base(%base{$d}); $t .= lc if $d eq 'x'; same-str(sprintf(('%' ~ $f ~ $w ~ $d), $v), fitted('', $f.contains('#') && $v ?? %mark{$d} !! '', $t, '-', +$w)) };

done-laws;
