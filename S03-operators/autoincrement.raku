# Laws behind roast/S03-operators/autoincrement.t, increment.t and autoincrement-range.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = ints;
my @q = rats(:n(80));
my @f = finite-nums(:n(80)).grep(*.abs < 1e15).list;
my @x = flat @i, @q;

law 'a++ returns the old value and adds one', @x, -> $a { my $p = $a; my $r = $p++; same($r, $a) && same($p, $a + 1) };
law '++a adds one and returns the new value', @x, -> $a { my $p = $a; my $r = ++$p; same($r, $a + 1) && same($p, $a + 1) };
law 'a-- returns the old value and takes one', @x, -> $a { my $p = $a; my $r = $p--; same($r, $a) && same($p, $a - 1) };
law '--a takes one and returns the new value', @x, -> $a { my $p = $a; my $r = --$p; same($r, $a - 1) && same($p, $a - 1) };
law '++ then -- is back where it started',   @x, -> $a { my $p = $a; $p++; $p--; my $q = $a; --$q; ++$q; same($p, $a) && same($q, $a) };
law 'succ and pred are + 1 and - 1',         @x, -> $a { same($a.succ, $a + 1) && same($a.pred, $a - 1) && same($a.succ.pred, $a) };
law 'Nums step by one',                      @f, -> $a { my $p = $a; $p++; my $q = $a; $q--; equal($p, $a + 1) && equal($q, $a - 1) && $p ~~ Num };
law 'n increments make n',                   (0 .. 40).list, -> $n { my $p = 0; $p++ for ^$n; my $q = 0; ++$q for ^$n; my $r = $n; $r-- for ^$n; equal($p, $n) && equal($q, $n) && equal($r, 0) };
law 'increments on array and hash elements', pairs-of(@i, (0 .. 5).list), -> $a, $k { my @l = $a xx 6; @l[$k]++; ++@l[$k]; my %h; %h{$k}++; %h{$k}++; %h<other>--;
    same(@l[$k], $a + 2) && equal(@l.sum, 6 * $a + 2) && same(%h{$k}, 2) && same(%h<other>, -1) };
law 'an undefined variable counts from zero', [1], -> $ { my $p; my $r = $p++; my $q; ++$q; my $d; $d--; my Int $t; my $u = $t++; my $e; --$e;
    ('a++ gives 0' => same($r, 0), 'then 1' => same($p, 1), '++a' => same($q, 1), 'a--' => same($d, -1), 'typed' => same($u, 0) && same($t, 1), '--a' => same($e, -1)) };
law 'Bool: ++ gives True and -- gives False', (True, False), -> $b { my $p = $b; $p++; my $q = $b; $q--; my $r = $b; my $old = $r++; same($p, True) && same($q, False) && same($old, $b) };
law 'the increment happens once, whatever the expression', pairs-of((0 .. 20).list, (0 .. 20).list), -> $a, $b { my $p = $a; my $r = $p++ + $b; my $q = $a; my $s = ++$q * $b; my @l = 0 xx 30; my $k = $a; @l[$k++] = 1;
    equal($r, $a + $b) && equal($p, $a + 1) && equal($s, ($a + 1) * $b) && equal($k, $a + 1) && @l[$a] == 1 && @l.sum == 1 };

# Strings: the last alphanumeric part steps like an odometer.
my @alnum = flat 'a' .. 'z', 'A' .. 'Z', '0' .. '9';
my @w = flat <a z Z 9 az zz Az zZ a9 Zz99 a0 b09 abc>, (^150).map({ (^(1 + rnd(5))).map({ one-of(@alnum) }).join });
sub odometer(Str $s) {                       # the successor of an alphanumeric word, worked out by hand
    my @c = $s.comb; my $k = @c.end;
    loop {
        my $c = @c[$k];
        if $c eq 'z' { @c[$k] = 'a' } elsif $c eq 'Z' { @c[$k] = 'A' } elsif $c eq '9' { @c[$k] = '0' } else { @c[$k] = ($c.ord + 1).chr; return @c.join }
        if $k == 0 { return ($c eq '9' ?? '1' !! @c[0]) ~ @c.join }
        $k--;
    }
}
law 'the successor of a word is the odometer step', @w, -> $s { same-str($s.succ, odometer($s)) };
law 's++ is s.succ, and returns the old string', @w, -> $s { my $p = $s; my $r = $p++; my $q = $s; ++$q; same-str($r, $s) && same-str($p, $s.succ) && same-str($q, $s.succ) };
law 'the successor is never shorter, and sorts after when it is as long', @w, -> $s { my $t = $s.succ; $t.chars >= $s.chars && ($t.chars > $s.chars || $t gt $s) };
law 'pred undoes succ when the length did not change', @w, -> $s { my $t = $s.succ; $t.chars > $s.chars || same-str($t.pred, $s) };
law 'the successor keeps the kind of every character', @w, -> $s { my $t = $s.succ; my &kind = { $_ ~~ /<[a..z]>/ ?? 'l' !! $_ ~~ /<[A..Z]>/ ?? 'u' !! 'd' };
    $t.chars > $s.chars || same-str($t.comb.map(&kind).join, $s.comb.map(&kind).join) };
law 'a string of digits steps as the number, keeping its width', (0 .. 300).list, -> $n { my $s = $n.fmt('%05d'); same-str($s.succ, ($n + 1).fmt('%05d')) && ($n == 0 || same-str($s.pred, ($n - 1).fmt('%05d'))) };
law 'only the part before the first dot steps', pairs-of(@w, <txt 9 z a.b>), -> $s, $ext { same-str("$s.$ext".succ, $s.succ ~ ".$ext") };
law 'the empty string stays empty',          [''], -> $s { $s.succ eq '' && $s.pred eq '' };

table 'succ', (flat <a z Z 9 Zz zz99 a-z a.b9 file.txt img009.png 0.9 1.5 -1 a_b éa é ß Ω ω я Я ٩ ９ ⅻ ⓩ z9! !! a.b.c>, ' ', 'a b', 'K9 ', "\x[1F600]", 'αω', 'ת', '๙', '☆', '9.z'), -> $s { $s.succ };
table 'pred', (flat <b a1 A1 10 b0 Ba ba img010.png 1.0 β Б>, 'a b', 'c.txt'), -> $s { $s.pred };

done-laws;
