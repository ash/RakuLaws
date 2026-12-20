# Laws behind roast/S03-operators/autoincrement-range.t, autoincrement.t and increment.t:
# strings of any script as odometers, Bool, undefined variables and a class's own succ and pred.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The wheels: letters start again at the first letter, digits at zero. The final sigma is not on one.
my @letters = ('A' .. 'Z').List, ('a' .. 'z').List, (0x391 .. 0x3A9).grep(* != 0x3A2).map(*.chr).List, (0x3B1 .. 0x3C9).grep(* != 0x3C2).map(*.chr).List, (0x5D0 .. 0x5EA).map(*.chr).List;
my @digits  = (0x30, 0x660, 0x966, 0x9E6, 0xA66, 0xAE6, 0xB66, 0xE50).map(-> $z { ($z .. $z + 9).map(*.chr).List });
my @wheels  = |@letters, |@digits;
my %wheel; for @wheels -> $w { %wheel{$_} = $w for $w.list }
my %place; for @wheels -> $w { %place{$w[$_]} = $_ for ^$w }
my %digit; for @digits -> $w { %digit{$_} = True for $w.list }

# One step up or down of a word, turned by hand. Down from the smallest word of its length is Nil.
sub up($s) { my @c = $s.comb; my $k = @c.end;
    while $k >= 0 { my $w = %wheel{@c[$k]}; my $at = %place{@c[$k]} + 1; @c[$k] = $w[$at % $w]; return @c.join if $at < $w; $k-- }
    (%digit{@c[0]} ?? %wheel{@c[0]}[1] !! @c[0]) ~ @c.join }
sub down($s) { my @c = $s.comb; my $k = @c.end;
    while $k >= 0 { my $w = %wheel{@c[$k]}; my $at = %place{@c[$k]} - 1; @c[$k] = $w[$at]  if $at >= 0; return @c.join if $at >= 0; @c[$k] = $w[$w - 1]; $k-- }
    Nil }

# Every wheel at its ends: alone, twice, after a letter, and before letters.
my @edges = @wheels.map(-> $w { my ($a, $b, $y, $z) = $w[0], $w[1], $w[$w - 2], $w[$w - 1];
    |($a, $b, $z, "$z$z", "$a$a$a", "$b$a$a", "$a$z$z", "A$a", "A$b", "A$y", "A$z", "B$a", "K$z", "{$a}ZZ", "{$b}AA", "{$z}ZZ") });
my @named = <ZZ AAA 0A 0B 0Z 1A A99 B00 zz aaa 0a 0b 0z 1a a99 b00 99 100 A0 A1 A9 B0 0ZZ 1AA zi zj zr zs A00>.map(~*);
my @mixed = (^150).map({ (^(1 + rnd(4))).map({ one-of(one-of(@wheels)) }).join });
my @words = (|@edges, |@named, |@mixed).List;

law 'a word of any script steps up as an odometer, each place in its own script', @words, -> $s { my $want = up($s); my $p = $s; my $new = ++$p; my $q = $s; my $old = $q++;
    ('++s' => same-str($new, $want), 'left in s' => same-str($p, $want), 's++' => same-str($old, $s), 'after s++' => same-str($q, $want), 'succ' => same-str($s.succ, $want)) };
law 'a word of any script steps down as an odometer, and fails below the smallest', @words, -> $s { my $want = down($s);
    if $want.defined { my $p = $s; my $new = --$p; my $q = $s; my $old = $q--;
        ('--s' => same-str($new, $want), 'left in s' => same-str($p, $want), 's--' => same-str($old, $s), 'after s--' => same-str($q, $want), 'pred' => same-str($s.pred, $want)) }
    else { my $p = $s; my $r = --$p; my $failed = $r ~~ Failure; $r.so; my $t = $s.pred; my $f = $t ~~ Failure; $t.so; ('--s' => $failed, 'pred' => $f) } };
law 'the steps go over a code point that no letter has', [(0x3A1 => 0x3A3),], -> $p { my $s = $p.key.chr; same-str(++$s, $p.value.chr) && same-str(--$s, $p.key.chr) };
law 'only the word steps: what is before it and after its first dot stays', (('', '123', '.456'), |triples-of(('', '/tmp/', 'a-', '(', '12 ', '$').List, <pix000 pix001 123 124 A9 b0 zz 7 09>.map(~*).List, ('', '.jpg', '.456', '.tar.gz').List, :n(150))).List, -> $pre, $word, $post {
    my $s = "$pre$word$post"; my $p = $s; ++$p; my $q = $s; my $want = down($word); my $r = --$q; my $low = $r ~~ Failure; $r.so if $low;
    ('++' => same-str($p, $pre ~ up($word) ~ $post), '--' => ($want.defined ?? same-str($q, $pre ~ $want ~ $post) !! $low)) };
sub sup($t) { $t.trans('0123456789' => '⁰¹²³⁴⁵⁶⁷⁸⁹') }
law 'superscript digits step and carry as digits do, and back keeping the width', (0 .. 120).List, -> $n { my $s = sup(~$n); my $old = $s++; my $t = sup(($n + 1).fmt('%03d')); my $new = --$t;
    ('s++' => same-str($old, sup(~$n)), 'after' => same-str($s, sup(~($n + 1))), '--s' => same-str($new, sup($n.fmt('%03d')))) };
law 'a hundred steps in a row from superscript zero', [1], -> $ { my $a = '⁰'; my @up = (^101).map({ $a++ }); my @down = (^101).map({ --$a });
    ('up' => same-str(~@up, ~(^101).map({ sup(~$_) })), 'down' => same-str(~@down, ~(0 .. 100).reverse.map({ sup($_.fmt('%03d')) }))) };

law '++ leaves True and -- leaves False in a Bool, undefined or not', (|((Bool, False, True) X (True, False)), |pairs-of((Bool, False, True).List, (True, False).List, :n(24))).List, -> $was, $up { my Bool $p = $was; my Bool $q = $was; my Bool $r = $was;
    my $after = $up ?? $p++ !! $p--; my $before = $up ?? ++$q !! --$q; my $free = $was; $up ?? $free++ !! $free--;
    ('postfix gives the old' => same($after, $was.so), 'and leaves' => same($p, $up), 'prefix gives the new' => same($before, $up), 'and leaves it' => same($q, $up), 'untyped' => same($free, $up),
     'succ or pred' => same($up ?? $r.succ !! $r.pred, $up)) };
law 'undefined counts as zero, and prefix gives the new value', (Any, Mu, Int, Num, Rat).List, -> Mu $T { my Mu $p = $T; my $a = $p++; my Mu $q = $T; my $b = $q--; my Mu $r = $T; my $c = ++$r; my Mu $s = $T; my $d = --$s;
    ('x++' => equal($a, 0) && equal($p, 1), 'x--' => equal($b, 0) && equal($q, -1), '++x' => equal($c, 1) && equal($r, 1), '--x' => equal($d, -1) && equal($s, -1)) };
class Dial { has Int $.value; has Int $.step; method succ { Dial.new(value => $!value + $!step, :$!step) }; method pred { Dial.new(value => $!value - 2 * $!step, :$!step) } }
law '++ and -- ask an object for its own succ and pred', (|((0, 42), (100, 21)), |pairs-of(ints(:n(40)), small-ints(), :n(150))).List, -> $v, $n { my sub dial { Dial.new(value => $v, step => $n) }; my $p = dial; my $q = dial; my $r = dial; my $s = dial;
    my $a = $p++; my $b = ++$q; my $c = $r--; my $d = --$s;
    ('o++' => equal($a.value, $v) && equal($p.value, $v + $n), '++o' => equal($b.value, $v + $n) && equal($q.value, $v + $n), 'o--' => equal($c.value, $v) && equal($r.value, $v - 2 * $n), '--o' => equal($d.value, $v - 2 * $n) && equal($s.value, $v - 2 * $n)) };
law '++ and -- on a declaration step the new variable', [1], -> $ { my $a = (my $i)++; my $b = ++(my $j); my $c = (my $k)--; my $d = --(my $l); ('a' => same($a, 0) && same($i, 1), 'b' => same($b, 1) && same($j, 1), 'c' => same($c, 0) && same($k, -1), 'd' => same($d, -1) && same($l, -1)) };

done-laws;
