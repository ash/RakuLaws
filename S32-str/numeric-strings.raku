# Laws behind roast/S32-str/numeric.t, val.t and parse-base.t: every way to write a number in a string. Each string is built
# from parts whose value is known, so that the answer is put together beside it: signs, underscores, radixes, exponents, products, fractions, complex numbers.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @signs = ('', 1), ('+', 1), ('-', -1), ("\x[2212]", -1);
# Digits in a base, with an underscore between some of them, beside the number they write.
sub digits($base, $n, :$under = True, :$lead = 0) { my @d = (^$n).map({ rnd($base) }); @d[0] = 1 + rnd($base - 1) if $lead; my $text = '';
    for ^@d -> $i { my $c = @d[$i].base(36); $c = $c.lc if rnd(2); $text ~= '_' if $i && $under && rnd(3) == 0; $text ~= $c }; ($text, (0, |@d).reduce({ $^a * $base + $^b }), $n) }
sub whole($base = 10, :$max = 6) { digits($base, 1 + rnd($max), :lead) }
# Same type, and the same value to the last digits a Num has.
sub reads($text, $want) { my $got = $text.Numeric; my $val = val($text); my $plus = +$text;
    ('type' => $got.WHAT === $want.WHAT || Mismatch.new(:$got, :$want, how => 'type'), 'value' => $want ~~ Num | Complex ?? near($got, $want, :tol(1e-14)) !! $got == $want || Mismatch.new(:$got, :$want), '+' => $plus === $got || $plus eqv $got,
     'val' => $val.^name eq $want.^name ~ 'Str' && $val.Str eq $text && ($val.Numeric eqv $got || Mismatch.new(got => $val, want => $got))) }
sub refused($text) { my $f = $text.Numeric; my $e = exception-of({ $text.Numeric }); ('Failure' => $f ~~ Failure && !$f, 'X::Str::Numeric' => $e ~~ X::Str::Numeric, '+' => throws-a({ +$text }, X::Str::Numeric), 'val' => val($text).WHAT === Str) }

my %prefix = '0b' => 2, '0o' => 8, '0d' => 10, '0x' => 16;
my @prefixes = <0b 0o 0d 0x>;
law 'a radix prefix: a sign, underscores, also one after the prefix, digits in either case', (|(('0b1_1_1', 7), ('+0b111', 7), ('-0b111', -7), ('0b_1', 1), ('+0o77', 63), ('-0o77', -63), ('-0d123', -123), ('0xaF', 175)),
    |(^200).map({ my $p = one-of(@prefixes); my ($s, $f) = one-of(@signs).list; my ($t, $v) = digits(%prefix{$p}, 1 + rnd(12)).list; ($s ~ $p ~ (rnd(4) ?? '' !! '_') ~ $t, $f * $v) })), -> $t, $v { reads($t, $v) };
law 'a radix prefix with a fraction is a Rat', (|(('0b111.11', 7.75), ('0o111.11', 73.140625), ('0d111.11', 111.11), ('0x111.11', 273.06640625)),
    |(^150).map({ my $p = one-of(@prefixes); my $b = %prefix{$p}; my ($s, $f) = one-of(@signs).list; my ($t, $v) = digits($b, 1 + rnd(5)).list; my ($u, $w, $n) = digits($b, 1 + rnd(5)).list; ("$s$p$t.$u", $f * ($v + $w / $b ** $n)) })), -> $t, $v { reads($t, $v) };
law 'a radix prefix with a digit the radix does not have, with nothing, or with something after it, is refused', (|<0b112 0b 0o8 0o 0da 0d 0xag 0x 0xaf- 0b1.1e10 0b12 0o78 0d1f 0x1g 0b1_ 0x1__2 0o7+>, |@prefixes.map(-> $p { |@signs.map({ .[0] ~ $p ~ '1' ~ %prefix{$p}.base(36) }).grep({ $p ne '0x' && $p ne '0d' }), |('-', '_', 'z', '+', '/').map({ $p ~ '1' ~ $_ }) }).flat), -> $t { refused($t) };
law 'the form :radix<...>: a sign before it, underscores in the radix and the digits, digits in either case', (|(('-:10<42>', -42), ('-:1_0<4_2>', -42), (':36<aZ>', 395), (':2<11>', 3)),
    |(^200).map({ my $b = 2 + rnd(35); my ($s, $f) = one-of(@signs).list; my ($t, $v) = digits($b, 1 + rnd(9)).list; my $r = $b > 9 && !rnd(3) ?? ~$b.substr(0, 1) ~ '_' ~ ~$b.substr(1) !! ~$b; ("$s:$r\<$t\>", $f * $v) })), -> $t, $v { reads($t, $v) };
law 'the form :radix<...> with a fraction is a Rat', (|(('-:10<4_2.3_5>', -42.35), ('-:8<4_2.3_5>', -34.453125)),
    |(^150).map({ my $b = 2 + rnd(35); my ($s, $f) = one-of(@signs).list; my ($t, $v) = digits($b, 1 + rnd(4)).list; my ($u, $w, $n) = digits($b, 1 + rnd(4)).list; ("$s:$b\<$t.$u\>", $f * ($v + $w / $b ** $n)) })), -> $t, $v { reads($t, $v) };
law 'a malformed :radix<...> is refused: the radix, the digits, an underscore at an end, no bracket', (':2<2>', ':37<8>', ':10<8_>', ':10<_8>', ':18<>', ':10<8', ':2.4<01>', ':10<12f>', ':1b<10>', ':10<>', ':_2<01>', ':2<_01>', ':2<01_>', ':_2_<_0_1_>_', ':2<1.3>', '0b1.1e10', ':2<10dlk', ':2lks01>',
    |(2 .. 35).map({ ":$_\<1{.base(36)}\>" }), |(37 .. 45).map({ ":$_\<1\>" }), |(3, 8, 16).map(-> $b { |(":$b\<1__2\>", ":$b\<1", ":$b", ":$b\<1.\>", ":$b\<\>1", ":$b\<1 2\>") }).flat), -> $t { refused($t) };

law 'a decimal takes a sign and underscores, and is a Rat', (|(('+123.0', 123.0), ('+1_2_3.0_0', 123.0), ("\x[2212]42.72", -42.72), ('.1_3', .13), ('00_00.1_3', .13)),
    |(^200).map({ my ($s, $f) = one-of(@signs).list; my ($t, $v) = digits(10, rnd(5) + 1).list; my ($u, $w, $n) = digits(10, rnd(5) + 1).list; ("$s$t.$u", $f * ($v + $w / 10 ** $n)) })), -> $t, $v { reads($t, $v) };
law 'an exponent: a sign on the number and on the exponent, underscores in both, and the answer is a Num', (|(("\x[2212]123e0", -123e0), ('+123.0_1e2', 12301e0), ('+123.0_1e0_2', 12301e0), ('-123e+0', -123e0), ("\x[2212]123e+0", -123e0), ('1_2_3E0_0', 123e0), ("123E\x[2212]0", 123e0), ('-123E+0_1', -1230e0), ("1230E\x[2212]1", 123e0), ('-12E+1', -120e0),
    ("\x[2212]42e0", -42e0), ("42e\x[2212]10", 42e-10), ("\x[2212]42e\x[2212]10", -42e-10)),
    |(^250).map({ my ($s, $f) = one-of(@signs).list; my ($t, $v) = whole().list; my ($u, $w, $n) = rnd(2) ?? digits(10, rnd(3) + 1).list !! ('', 0, 0); my ($S, $F) = one-of(@signs).list; my ($e, $E) = digits(10, 1 + rnd(2)).list; ($s ~ $t ~ ($n ?? ".$u" !! '') ~ one-of(<e E>) ~ $S ~ $e, ($f * ($v + $w / 10 ** $n) * 10 ** ($F * $E)).Num) })), -> $t, $v { reads($t, $v) };
law 'an exponent or a complex number that is malformed is refused', <120e 120e2_ 120e+ 1e2e3 e5 1e1.5 1e_2 120_e2 3+3i+4i 3+3+4i 3+Infi 3i+ 3+i4 1+2j 1++2i 3i3>, -> $t { refused($t) };
law 'a complex number: either part an Int, a decimal, or with an exponent, with i or \i', (|(('-1-2\i', -1-2i), ('-1.0-2.0\i', -1-2i), ('-1.0e0-2.0e0\i', -1-2i), ('-1.0e0_0-2.0e0_0\i', -1-2i), ('3+Inf\i', Complex.new(3e0, Inf)), ('Inf+2e2i', Complex.new(Inf, 200e0)), ("\x[2212]10i", -10i), ("\x[2212]10-10i", -10-10i), ("10\x[2212]10i", 10-10i), ("\x[2212]10\x[2212]10i", -10-10i), ('42i', 42i), ('4_2\i', 42i)),
    |(^200).map({ my sub part { my ($t, $v) = whole(:max(3)).list; given rnd(3) { $t ~= '.5' if $_; $v += 0.5 if $_; if $_ == 2 { my $e = rnd(3); $t ~= "e$e"; $v *= 10 ** $e } }; ($t, $v) }; my ($s, $f) = one-of(@signs).list; my ($S, $F) = one-of(@signs[1 .. 3]).list; my ($a, $A) = part().list; my ($b, $B) = part().list; ($s ~ $a ~ $S ~ $b ~ one-of(('i', '\i')), Complex.new(($f * $A).Num, ($F * $B).Num)) })), -> $t, $v { reads($t, $v) };
law 'i alone, with U+2212 before it, is minus i', ("\x[2212]i" => -i, "\x[2212]10-i" => -10-i, "10\x[2212]i" => 10-i, "\x[2212]10\x[2212]i" => -10-i), -> $p { my $got = +$p.key; $got.so; $got ~~ Complex && alike($got, $p.value) };
law 'a fraction a/b: a sign on either part, underscores, decimals in either part', (|(('+3/2', 1.5), ('42/15', 2.8), ('42/-15', -2.8), ("42/\x[2212]1_5", -2.8), ('42.15/15', 2.81), ('42/15.45', 280/103), ('4_2.1_5/-1_5.4_5', -281/103)),
    |(^200).map({ my sub part { my ($t, $v) = whole(:max(3)).list; if rnd(2) { my ($u, $w, $n) = digits(10, 1 + rnd(2)).list; $t ~= ".$u"; $v += $w / 10 ** $n }; ($t, $v) }; my ($s, $f) = one-of(@signs).list; my ($S, $F) = one-of(@signs).list; my ($a, $A) = part().list; my ($b, $B) = part().list; ("$s$a/$S$b", $f * $A / ($F * $B)) })), -> $t, $v { reads($t, $v) };
# In val.t: 2*10**3, of any kind of number, is the product. An Int stays an Int unless the power goes below zero.
law 'a product a*b**c is that number: an Int of an Int, a Rat of a decimal', (|(('2*10**3', 2000), ('2*-1_0**3', -2000), ("2*\x[2212]10**3", -2000), ('2*+1_0**3', 2000), ('2*10**+3', 2000), ('42.25*10**4', 422500.0), ('4_2.2_5*1_0**4', 422500.0), ('0b1111*10**3', 15000), ('0xf*10**3', 15000), ('0o1.4*10**3', 1500.0), ('0x1.8*10**3', 1500.0)),
    |(^120).map({ my ($t, $v) = whole(:max(3)).list; my $d = rnd(2); my $b = 2 + rnd(9); my $e = rnd(6); ("$t" ~ ($d ?? '.5' !! '') ~ "*$b**$e", $d ?? ($v + 0.5) * $b ** $e !! $v * $b ** $e) })), -> $t, $v { reads($t, $v) };
law 'white space around a number is no part of it, and stays in the string of val', triples-of(('42', '4_2.1_3', '0x2a', '42e-2', '42/15', '42+34i', '.13', '0b1_11', '2*10**3', '42\i'), ('', ' ', "\t", "\n"), ('', ' ', '  ')), -> $t, $l, $r { my $v = $t.Numeric; my $x = $l ~ $t ~ $r; $x.Numeric eqv $v && val($x).Str eq $x && val($x).Numeric eqv $v };
law 'one character that is a fraction is that Rat', ('½' => 1/2, '↉' => 0/3, '⅓' => 1/3, '⅔' => 2/3, '¼' => 1/4, '¾' => 3/4, '⅕' => 1/5, '⅖' => 2/5, '⅗' => 3/5, '⅘' => 4/5, '⅙' => 1/6, '⅚' => 5/6, '⅐' => 1/7, '⅛' => 1/8, '⅜' => 3/8, '⅝' => 5/8, '⅞' => 7/8, '⅑' => 1/9, '⅒' => 1/10), -> $p { my $v = val($p.key); $v ~~ RatStr && (+$v).WHAT === Rat && +$v == $p.value && $v.Str eq $p.key };

# What is no number
my @not = ('a', 'abc', "34\x[308]5", '12a', '--1', '1 2', '1.2.3', '$5', 'one', '+', '-', '.');
law 'Int, UInt, Numeric and Rat of what is no number is a Failure, which throws when it is used', pairs-of(@not, (Int => *.Int, UInt => *.UInt, Numeric => *.Numeric, Rat => *.Rat, Num => *.Num)), -> $t, $p { my \f = $p.value.($t);
    ('Failure' => f ~~ Failure && !f, 'X::Str::Numeric' => f.exception ~~ X::Str::Numeric, 'source' => f.exception.source eq $t, 'used' => throws-a({ $p.value.($t) * 2 }, X::Str::Numeric) && throws-a({ $p.value.($t) + 1 }, X::Str::Numeric)) };

# parse-base
sub pb-both($t, $b, &check) { check({ $t.parse-base($b) }) && check({ parse-base($t, $b) }) }
law 'parse-base of digits in any case with a sign and a fraction', (|(('+.42', 10, .42), ("\x[2212].42", 10, -.42), ('-.42', 10, -.42)), |(^200).map({ my $b = 2 + rnd(35); my ($s, $f) = one-of(@signs).list; my ($t, $v) = rnd(4) ?? digits($b, 1 + rnd(8), :!under).list !! ('', 0); my ($u, $w, $n) = digits($b, 1 + rnd(8), :!under).list; ("$s$t.$u", $b, $f * ($v + $w / $b ** $n)) }).eager).grep({ !(.[0] ~~ /^ <[-\x[2212]]> 0+ '.'/) }).List, -> $t, $b, $v {
    pb-both($t, $b, -> &f { my $r = f(); $r ~~ Rat && $r == $v || Mismatch.new(got => $r, want => $v) }) };
law 'parse-base of every letter and digit in both cases, with a fraction', (36,), -> $b { my $all = ('0' .. '9', 'a' .. 'z', 'A' .. 'Z').flat.join; my $v = (|(0 .. 9), |(10 .. 35), |(10 .. 35)).reduce({ $^a * 36 + $^b }); pb-both("$all.$all", 36, -> &f { near(f().Num, ($v + $v / 36 ** 62).Num) }) };
law 'parse-base takes the digits of any script, in the fraction too', (^100).map({ my @zero = 0x660, 0x966, 0x9E6, 0xFF10, 0x1D7CE, 0x6F0; my @d = (^(1 + rnd(5))).map({ (one-of(@zero), rnd(10)) }); my @e = (^(1 + rnd(5))).map({ (one-of(@zero), rnd(10)) }); (@d.map({ (.[0] + .[1]).chr }).join, @e.map({ (.[0] + .[1]).chr }).join, @d.map(*[1]).join, @e.map(*[1]).join) }), -> $a, $b, $x, $y {
    pb-both("$a.$b", 10, -> &f { near(f(), "$x.$y".Rat) }) && pb-both($a, 10, -> &f { same(f(), $x.Int) }) };
# The place of the first character that is no digit of the radix, counted with the sign and the point.
my @bad = (|(('###', 20, 0), ('-1238321', 8, 4), ("\x[2212]1.5x", 8, 4), ('1.x', 9, 2), ('+1.5x', 8, 4)), |(^200).map({ my $b = 2 + rnd(34); my ($s, $f) = one-of(@signs).list; my ($t) = digits($b, 1 + rnd(5), :!under).list; my ($u) = digits($b, 1 + rnd(5), :!under).list; my $before = rnd(2) ?? $s ~ $t !! "$s$t.$u"; ($before ~ one-of(('#', 'é', $b.base(36))) ~ one-of(('', '1')), $b, $before.chars) })).List;
law 'parse-base refuses a character that is no digit, and says the radix, the string and the place', @bad, -> $t, $b, $pos { pb-both($t, $b, -> &f { my $e = exception-of(&f); $e ~~ X::Str::Numeric && $e.source eq $t && $e.reason.contains("base-$b") && equal($e.pos, $pos) }) };
law 'parse-base keeps the sign of a number whose whole part is zero', (('-0.1', 2, -1/2), ('-000.1', 2, -1/2), ("\x[2212]0.5", 10, -1/2), ('-0.Z', 36, -35/36), ('-0.08', 16, -1/32), ('-.5', 10, -1/2), ('+0.5', 10, 1/2)), -> $t, $b, $v { same($t.parse-base($b), $v) };

done-laws;
