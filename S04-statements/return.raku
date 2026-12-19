# Laws behind roast/S04-statements/return.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = flat small-ints(:max(12)), ints(:n(40));
my @lists = int-lists;
my @lk    = pairs-of(@lists, (-5 .. 5).list, :n(200));

law 'the value of a sub is its last statement, or what return gives', @ints, -> $x {
    my sub implicit($v) { $v + 1 }
    my sub explicit($v) { return $v + 1 }
    my sub early($v)    { return $v + 1; $v - 100 }
    ('implicit' => equal(implicit($x), $x + 1), 'explicit' => equal(explicit($x), $x + 1), 'early' => equal(early($x), $x + 1)) };
law 'nothing after return runs', @ints, -> $x {
    my $after = False;
    my sub f($v) { return $v if $v > 0; $after = True; -$v }
    my $r = f($x);
    ('value' => equal($r, $x.abs), 'after' => $after === !($x > 0)) };
law 'return from inside a loop ends the sub: the first item that matches', @lk, -> @l, $k {
    my $visited = 0;
    my sub find(@items) { for @items { $visited++; return $_ if $_ >= $k }; Nil }
    my $r = find(@l);
    my $at = @l.first(* >= $k, :k);
    ('value' => ($at.defined ?? $r === @l[$at] !! !$r.defined), 'visited' => equal($visited, $at.defined ?? $at + 1 !! @l.elems)) };
law 'return from nested loops and blocks ends the sub', @lk, -> @l, $k {
    my sub find(@items) {
        for @items -> $x {
            for @items -> $y {
                if $x + $y == $k { { return ($x, $y) } }
            }
        }
        return ();
    }
    my @model = (@l X @l).first({ .[0] + .[1] == $k }) // ();
    alike(find(@l).List, @model.List) };
law 'return from while and loop gives the counter where it stopped', pairs-of((0 .. 10).list, (0 .. 12).list, :n(120)), -> $n, $k {
    my sub w { my $i = 0; while $i < $n { return $i if $i == $k; $i++ }; -1 }
    my sub l { loop (my $i = 0; $i < $n; $i++) { return $i if $i == $k }; -1 }
    my $want = $k < $n ?? $k !! -1;
    ('while' => equal(w(), $want), 'loop' => equal(l(), $want)) };
law 'a bare return gives Nil', @ints, -> $x {
    my sub f($v) { return; }
    my sub g($v) { return if True; $v }
    f($x) === Nil && g($x) === Nil };
law 'return with several values gives a List', pairs-of(@ints, @ints), -> $a, $b {
    my sub two($p, $q) { return $p, $q }
    my ($x, $y) = two($a, $b);
    ('type' => two($a, $b) ~~ List, 'elems' => equal(two($a, $b).elems, 2), 'first' => $x === $a, 'second' => $y === $b) };
law 'return of an array or a hash gives it back whole', @lists, -> @l {
    my sub arr(@v) { return @v }
    my sub hsh(@v) { my %h = @v.map({ "k$_" => $_ }); return %h }
    ('array' => alike([arr(@l)], [@l]), 'elems' => equal(arr(@l).elems, @l.elems),
     'hash' => hsh(@l) ~~ Hash && equal(hsh(@l).elems, @l.unique.elems)) };
law 'return in a block called by the sub returns from the sub', @ints, -> $x {
    my $after = False;
    my sub f($v) { my &b = { return $v * 2 }; b(); $after = True; 0 }
    equal(f($x), $x * 2) && !$after };
law 'return in a map block returns from the sub around it', @lk, -> @l, $k {
    my sub f(@items) { @items.map({ return 'found' if $_ == $k; $_ }).eager; 'none' }
    same-str(f(@l), @l.first(* == $k).defined ?? 'found' !! 'none') };
law 'return works the same in a method and in an anonymous sub', @ints, -> $x {
    my class C { method m($v) { return $v + 1 if $v > 0; $v - 1 } }
    my &anon = sub ($v) { return $v + 1 if $v > 0; $v - 1 };
    my $want = $x > 0 ?? $x + 1 !! $x - 1;
    ('method' => equal(C.m($x), $want), 'anon' => equal(anon($x), $want)) };
law 'return inside if, unless, given and when', @ints, -> $x {
    my sub f($v) {
        if $v > 5 { return 'big' }
        unless $v >= 0 { return 'neg' }
        given $v { when 0 { return 'zero' } }
        'small';
    }
    same-str(f($x), $x > 5 ?? 'big' !! $x < 0 ?? 'neg' !! $x == 0 ?? 'zero' !! 'small') };
law 'a recursive sub returns through every level', (0 .. 15).list, -> $n {
    my sub fact($k) { return 1 if $k <= 1; return $k * fact($k - 1) }
    my sub depth($k) { $k == 0 ?? 0 !! 1 + depth($k - 1) }
    equal(fact($n), [*] 1 .. $n) && equal(depth($n), $n) };
law 'return outside a routine is an error', [1], -> $x {
    use MONKEY-SEE-NO-EVAL;
    my $r = try EVAL '{ return 5 }; 6';
    !$r.defined && $!.defined };
law 'return-rw gives the container; return gives the value', @ints, -> $x {
    my $store = $x;
    my sub rw { return-rw $store }
    my sub ro { return $store }
    rw() = $x + 1;
    my $lived = (try { ro() = 0; True }) // False;
    ('rw' => equal($store, $x + 1), 'ro' => !$lived) };

done-laws;
