# Laws behind roast/S32-str/sprintf.t and sprintf-a.t, -b, -c, -d, -e, -f, -o, -s, -u, -x
# (format.t is about the Format class of 6.e and has no laws here)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @int = ints(:n(100));
my @nat = @int.map(*.abs).list;
my @s = strings(:n(80)).grep({ !.contains('%') }).list;
my @w = (0 .. 12).list;
sub pad-left($t, $w, $c = ' ')  { $c x (($w - $t.chars) max 0) ~ $t }
sub pad-right($t, $w)           { $t ~ ' ' x (($w - $t.chars) max 0) }

# %d and %i
law '%d of an Int is its string',            @int, -> $n { same-str(sprintf('%d', $n), ~$n) && same-str(sprintf('%i', $n), ~$n) };
law '%d reads back as the number',           @int, -> $n { same(+sprintf('%d', $n), $n) };
law '%d truncates a number that is not whole', rats, -> $r { same-str(sprintf('%d', $r), ~$r.truncate) || $r.truncate == 0 && $r < 0 };
law '%Nd pads on the left with spaces to N', pairs-of(@int, @w), -> $n, $w { same-str(sprintf(('%' ~ $w ~ 'd'), $n), pad-left(~$n, $w)) };
law '%-Nd pads on the right',                pairs-of(@int, @w), -> $n, $w { same-str(sprintf(('%-' ~ $w ~ 'd'), $n), pad-right(~$n, $w)) };
law '%0Nd pads with zeros after the sign',   pairs-of(@int, @w), -> $n, $w {
    same-str(sprintf(('%0' ~ $w ~ 'd'), $n), $n < 0 ?? '-' ~ pad-left(~$n.abs, $w - 1, '0') !! pad-left(~$n, $w, '0')) };
law '%+d always shows the sign',             @int, -> $n { same-str(sprintf('%+d', $n), ($n < 0 ?? '' !! '+') ~ $n) };
law '% d leaves a space where the sign would be', @int, -> $n { same-str(sprintf('% d', $n), ($n < 0 ?? '' !! ' ') ~ $n) };
law 'a width is never a limit',              pairs-of(@int, @w), -> $n, $w {
    equal(sprintf(('%' ~ $w ~ 'd'), $n).chars, $w max (~$n).chars) && same(+sprintf(('%0' ~ $w ~ 'd'), $n), $n) };
law '%*d takes the width from the arguments', pairs-of(@int, @w), -> $n, $w {
    same-str(sprintf('%*d', $w, $n), sprintf(('%' ~ $w ~ 'd'), $n)) && same-str(sprintf('%-*d', $w, $n), sprintf(('%-' ~ $w ~ 'd'), $n)) };
law '%.Nd is at least N digits',             pairs-of(@nat, (1 .. 12)), -> $n, $p { same-str(sprintf(('%.' ~ $p ~ 'd'), $n), pad-left(~$n, $p, '0')) };
law '%u of a natural number is its string',  @nat, -> $n { same-str(sprintf('%u', $n), ~$n) };

# %x, %X, %o, %b
law '%x, %X, %o and %b are the number in that base', @nat, -> $n {
    ('x' => same-str(sprintf('%x', $n), $n.base(16).lc), 'X' => same-str(sprintf('%X', $n), $n.base(16)),
     'o' => same-str(sprintf('%o', $n), $n.base(8)), 'b' => same-str(sprintf('%b', $n), $n.base(2))) };
law 'they read back as the number',          @nat, -> $n {
    ('x' => same(sprintf('%x', $n).parse-base(16), $n), 'X' => same(sprintf('%X', $n).parse-base(16), $n),
     'o' => same(sprintf('%o', $n).parse-base(8), $n), 'b' => same(sprintf('%b', $n).parse-base(2), $n)) };
law 'a negative number has a minus sign before its digits', @nat.grep(* > 0).list, -> $n {
    ('x' => same-str(sprintf('%x', -$n), '-' ~ sprintf('%x', $n)), 'o' => same-str(sprintf('%o', -$n), '-' ~ sprintf('%o', $n)),
     'b' => same-str(sprintf('%b', -$n), '-' ~ sprintf('%b', $n))) };
law '%X is the upper case of %x',            @nat, -> $n { same-str(sprintf('%X', $n), sprintf('%x', $n).uc) };
law '%#x, %#X, %#o and %#b put the prefix of the base before a number that is not 0', @nat.grep(* > 0).list, -> $n {
    ('x' => same-str(sprintf('%#x', $n), '0x' ~ sprintf('%x', $n)), 'X' => same-str(sprintf('%#X', $n), '0X' ~ sprintf('%X', $n)),
     'o' => same-str(sprintf('%#o', $n), '0' ~ sprintf('%o', $n)), 'b' => same-str(sprintf('%#b', $n), '0b' ~ sprintf('%b', $n)),
     'B' => same-str(sprintf('%#B', $n), '0B' ~ sprintf('%b', $n))) };
law 'width and zero padding work in every base', triples-of(@nat, @w, <x X o b>), -> $n, $w, $c { my $t = sprintf(('%' ~ $c), $n);
    ('spaces' => same-str(sprintf(('%' ~ $w ~ $c), $n), pad-left($t, $w)), 'zeros' => same-str(sprintf(('%0' ~ $w ~ $c), $n), pad-left($t, $w, '0')),
     'left' => same-str(sprintf(('%-' ~ $w ~ $c), $n), pad-right($t, $w))) };
law 'a number that is not whole is truncated first', rats.grep(* >= 0).list, -> $r {
    same-str(sprintf('%x', $r), sprintf('%x', $r.truncate)) && same-str(sprintf('%o', $r), sprintf('%o', $r.truncate))
        && same-str(sprintf('%b', $r), sprintf('%b', $r.truncate)) };

# %s and %c
law '%s is the string',                      @s, -> $x { same-str(sprintf('%s', $x), $x) };
law '%s of anything is its Str',             (flat @int.head(40), rats(:n(30)), True, False, 1e100, 1+2i), -> $v { same-str(sprintf('%s', $v), ~$v) };
law '%Ns and %-Ns pad to N characters',      pairs-of(@s, @w), -> $x, $w {
    ('right' => same-str(sprintf(('%' ~ $w ~ 's'), $x), pad-left($x, $w)), 'left' => same-str(sprintf(('%-' ~ $w ~ 's'), $x), pad-right($x, $w)),
     'star' => same-str(sprintf('%*s', $w, $x), pad-left($x, $w))) };
law '%.Ns takes the first N characters',     pairs-of(@s, @w), -> $x, $p { same-str(sprintf(('%.' ~ $p ~ 's'), $x), $x.substr(0, $p min $x.chars)) };
law '%N.Ms cuts, then pads',                 triples-of(@s, @w, @w), -> $x, $w, $p {
    same-str(sprintf(('%' ~ $w ~ '.' ~ $p ~ 's'), $x), pad-left($x.substr(0, $p min $x.chars), $w)) };
law '%c is chr',                             (flat 0x20 .. 0x7E, 0xA1 .. 0xFF, 0x410 .. 0x44F, 0x4E00 .. 0x4E10, 0x1F600 .. 0x1F608), -> $c {
    same-str(sprintf('%c', $c), $c.chr) && same-str(sprintf('%3c', $c), '  ' ~ $c.chr) && same-str(sprintf('%-3c', $c), $c.chr ~ '  ') };
law 'text without directives is itself, and %% is one %', pairs-of(@s, @s), -> $x, $y {
    ('plain' => same-str(sprintf($x), $x), '%%' => same-str(sprintf("$x%%$y"), "$x%$y"), 'around' => same-str(sprintf("$x%s$y", 'Z'), $x ~ 'Z' ~ $y)) };
law 'directives are filled in order',        triples-of(@int, @s, @nat), -> $n, $x, $m {
    same-str(sprintf('%d|%s|%x', $n, $x, $m), sprintf('%d', $n) ~ '|' ~ $x ~ '|' ~ sprintf('%x', $m)) };
law 'N$ picks the argument by its number',   triples-of(@int, @s, @nat), -> $n, $x, $m {
    ('swap' => same-str(sprintf('%2$s %1$d', $n, $x), "$x $n"), 'twice' => same-str(sprintf('%1$d %1$d', $n), "$n $n"),
     'three' => same-str(sprintf('%3$d-%1$d-%2$s', $n, $x, $m), "$m-$n-$x")) };
law 'too few or too many arguments throw',   pairs-of(@int, @int), -> $a, $b {
    ('few' => do { try sprintf('%d %d', $a); $!.defined }, 'many' => do { try sprintf('%d', $a, $b); $!.defined },
     'kind' => do { try sprintf('%d %d', $a); $! ~~ X::Str::Sprintf::Directives::Count }) };

# %f, %e, %g
my @hundredths = (^200).map({ rnd(20000001) - 10000000 }).list;
law '%.2f of a number with two decimals is that number written out', @hundredths, -> $k { my $r = $k / 100;
    same-str(sprintf('%.2f', $r), ($k < 0 ?? '-' !! '') ~ ($k.abs div 100) ~ '.' ~ sprintf('%02d', $k.abs mod 100)) };
law '%.Nf has N decimals and is within half a unit of the last', pairs-of(small-rats, (1 .. 8)), -> $r, $p { my $t = sprintf(('%.' ~ $p ~ 'f'), $r);
    ('shape' => ?($t ~~ /^ '-'? \d+ '.' \d ** {$p} $/), 'close' => ($t.Rat - $r).abs <= 1 / (2 * 10 ** $p)) };
law '%f is %.6f',                            rats, -> $r { same-str(sprintf('%f', $r), sprintf('%.6f', $r)) };
law '%.0f is a whole number within a half',  rats, -> $r { my $t = sprintf('%.0f', $r);
    ?($t ~~ /^ '-'? \d+ $/) && ($t.Int - $r).abs <= 1/2 };
law '%f of an Int is the Int with zeros after the point', @int.grep(*.abs < 2 ** 53).list, -> $n {
    same-str(sprintf('%f', $n), "$n.000000") && same-str(sprintf('%.1f', $n), "$n.0") };
law '%f of minus a number is minus %f of the number', rats.grep(* > 0).list, -> $r {
    so(sprintf('%.3f', $r) ~~ /^ <[0.]>+ $/) || same-str(sprintf('%.3f', -$r), '-' ~ sprintf('%.3f', $r)) };
law '%f pads like any other directive',      pairs-of(@hundredths, @w), -> $k, $w { my $t = sprintf('%.2f', $k / 100);
    ('spaces' => same-str(sprintf(('%' ~ $w ~ '.2f'), $k / 100), pad-left($t, $w)), 'left' => same-str(sprintf(('%-' ~ $w ~ '.2f'), $k / 100), pad-right($t, $w)),
     'plus' => same-str(sprintf('%+.2f', $k / 100), ($k < 0 ?? '' !! '+') ~ $t)) };
my @tame = tame-nums;
law '%e is one digit, a point, six digits and an exponent of at least two digits', (flat @tame, @tame.map(-*), 1e100, 1e-100, 12345e0), -> $x {
    ?(sprintf('%e', $x) ~~ /^ '-'? \d '.' \d ** 6 'e' <[+-]> \d\d+ $/) && ?(sprintf('%E', $x) ~~ /^ '-'? \d '.' \d ** 6 'E' <[+-]> \d\d+ $/) };
law '%e has one digit before the point, also when rounding carries or the number is a power of ten', pairs-of((1e15, 1e16, 1e22, 1e5, 99.9999999, 9.9999999, 0.99999999, 999999.99, 9.5, 0.095), (0 .. 6)), -> $x, $p {
    my $t = sprintf(('%.' ~ $p ~ 'e'), $x);
    ?($t ~~ /^ <[1..9]> [ '.' \d ** {$p} ]? 'e' <[+-]> \d\d+ $/) && near(+$t, $x, :tol(10e0 ** -$p)) };
law '%e reads back as the number, to the digits it shows', pairs-of((flat @tame, @tame.map(-*), 1e100, 1e-100), (1 .. 15)), -> $x, $p {
    near(+sprintf(('%.' ~ $p ~ 'e'), $x), $x, :tol(10e0 ** -$p)) };
law '%.16e reads back as the same Num',       finite-nums.grep(* != 0).list, -> $x { near(+sprintf('%.16e', $x), $x, :tol(1e-15)) };
law '%E is the upper case of %e',            @tame, -> $x { same-str(sprintf('%E', $x), sprintf('%e', $x).uc) };
law '%g reads back as the number, to six digits', (flat @tame, @tame.map(-*), 1e100, 1e-100, 1e-5, 123456789e0), -> $x {
    near(+sprintf('%g', $x), $x, :tol(1e-5)) };
law '%g is the shorter of %e and %f, without the zeros at the end', (flat @tame, 100000e0, 1000000e0, 0.0001e0, 0.00001e0), -> $x { my $t = sprintf('%g', $x);
    $t.chars <= sprintf('%e', $x).chars && !($t ~~ / '.' \d* 0 $/) };
law '%f, %e and %g of a whole number in a string', @int.grep(*.abs < 10 ** 6).list, -> $n {
    same-str(sprintf('%.2f', ~$n), sprintf('%.2f', $n)) && same-str(sprintf('%d', ~$n), ~$n) && same-str(sprintf('%e', ~$n), sprintf('%e', $n)) };

# fmt
law 'fmt is sprintf with one argument',      pairs-of(@int, ('%d', '%5d', '%-5d', '%05d', '%x', '%s', '%+d', '%.2f', '%e', '[%d]')), -> $n, $f {
    same-str($n.fmt($f), sprintf($f, $n)) };
law 'fmt without a format is %s',            (flat @int.head(40), @s.head(40)), -> $v { same-str($v.fmt, ~$v) };
law 'fmt of a string',                       pairs-of(@s, ('%s', '%10s', '%-10s', '%.3s', '<%s>')), -> $x, $f { same-str($x.fmt($f), sprintf($f, $x)) };
law 'fmt of a list formats each element and joins with a space, or with the separator given', pairs-of(int-lists, ('%d', '%03d', '%x', '<%s>')), -> @l, $f {
    ('space' => same-str(@l.fmt($f), @l.map({ sprintf($f, $_) }).join(' ')), 'sep' => same-str(@l.fmt($f, ', '), @l.map({ sprintf($f, $_) }).join(', ')),
     'default' => same-str(@l.fmt, @l.join(' '))) };
law 'fmt of a Pair and of a Hash take key and value', pairs-of(words-domain(:n(40)), @int), -> $k, $v {
    ('pair' => same-str(($k => $v).fmt('%s=%d'), "$k=$v"), 'default' => same-str(($k => $v).fmt, "$k\t$v"),
     'hash' => same-str(%($k => $v).fmt('%s:%d'), "$k:$v")) };
law 'the method sprintf of a format string', pairs-of(@int, @s), -> $n, $x { same-str('%d-%s'.sprintf($n, $x), sprintf('%d-%s', $n, $x)) };

my @directive = <d i u x X o b s c e E f g G>;
my @flags = '', '-', '+', ' ', '0', '#', '-+', '+0', '#0', '- ', '-0';
my @sizes = '', '1', '5', '12', '.0', '.1', '.3', '8.3', '3.8';
my @args = 0, 1, -1, 42, -42, 255, 3.14159, -2.5, 0.5, 1e10, 1e-10, 12345678901234567890, '12';     # no text that is not a number: Rakudo leaves a Failure behind for each, and warns
table 'sprintf', (^600).map({ ('%' ~ one-of(@flags) ~ one-of(@sizes) ~ one-of(@directive), one-of(@args)) }), -> $f, $v { sprintf($f, $v) };
table 'sprintf s', (('%s', '%5s', '%-5s', '%.2s', '%05s', '%+s', '% s', '%#s', '%5.1s', '%c') X ('abc', '', 'é𝄞x', 'a b')).map(*.List), -> $f, $v { sprintf($f, $v) };
table 'sprintf e', pairs-of(('%e', '%.0e', '%.3e', '%g', '%.3g', '%G', '%.10g', '%f', '%.0f', '%.1f'),
    (0, 0e0, -0e0, 0.5, 1.5, 2.5, 0.05, 0.15, 0.25, 1e15, 1e16, 1e21, 1e-4, 1e-5, 123456, 1234567, 0.000123456, Inf, -Inf, NaN, 1/3, 2/3, 99.9999999), :n(200)), -> $f, $v { sprintf($f, $v) };

done-laws;
