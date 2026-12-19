# Laws behind roast/S06-advanced/recurse.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @small = (1 .. 60).list;

sub gcd-by-subtraction { 
    return gcd-by-subtraction(@_[0] - @_[1], @_[1]) if @_[0] > @_[1];
    return gcd-by-subtraction(@_[0], @_[1] - @_[0]) if @_[0] < @_[1];
    @_[0]
}
sub factorial  { @_[0] < 2 ?? 1 !! @_[0] * factorial(@_[0] - 1) }
sub fibonacci  { @_[0] < 2 ?? 1 !! &?ROUTINE(@_[0] - 2) + &?ROUTINE(@_[0] - 1) }
sub ackermann  {
    return @_[1] + 1               if @_[0] == 0;
    return ackermann(@_[0] - 1, 1) if @_[1] == 0;
    ackermann(@_[0] - 1, ackermann(@_[0], @_[1] - 1))
}
sub takeuchi($x, $y, $z) {
    $y < $x ?? takeuchi(takeuchi($x - 1, $y, $z), takeuchi($y - 1, $z, $x), takeuchi($z - 1, $x, $y)) !! $y
}
sub hanoi($n, $from, $to, $via) { $n == 0 ?? () !! (|hanoi($n - 1, $from, $via, $to), ($from, $to), |hanoi($n - 1, $via, $to, $from)) }

law 'gcd by subtraction is gcd',                     pairs-of(@small, @small, :n(200)), -> $a, $b { equal(gcd-by-subtraction($a, $b), $a gcd $b) };
law 'the recursive factorial is the product',        (0 .. 40).list, -> $n { equal(factorial($n), [*] 1 .. $n) };
law 'recursion through &?ROUTINE: Fibonacci',        (0 .. 14).list, -> $n { equal(fibonacci($n), (1, 1, * + * ... *)[$n]) };
law 'the closed forms of the Ackermann function',    (0 .. 4).list,  -> $n {
    ('A(0,n)' => equal(ackermann(0, $n), $n + 1), 'A(1,n)' => equal(ackermann(1, $n), $n + 2),
     'A(2,n)' => equal(ackermann(2, $n), 2 * $n + 3), 'A(3,n)' => ($n > 2 || equal(ackermann(3, $n), 2 ** ($n + 3) - 3))) };
law 'the closed form of the Takeuchi function',      triples-of((0 .. 5).list, (0 .. 5).list, (0 .. 5).list, :n(100)), -> $x, $y, $z {
    equal(takeuchi($x, $y, $z), $x <= $y ?? $y !! $y <= $z ?? $z !! $x) };
law 'the towers of Hanoi take 2 ** n - 1 moves, all of them legal', (0 .. 7).list, -> $n {
    my %peg = a => [reverse 1 .. $n], b => [], c => [];
    my $legal = True;
    my @moves = hanoi($n, 'a', 'c', 'b');
    for @moves -> ($from, $to) {
        my $disc = %peg{$from}.pop;
        $legal = False if %peg{$to} && %peg{$to}.tail < $disc;
        %peg{$to}.push($disc);
    }
    ('moves' => equal(+@moves, 2 ** $n - 1), 'legal' => $legal, 'moved' => alike(%peg<c>, [reverse 1 .. $n])) };

# Counting up and down: the argument and what is computed from it stay the frame's own.
sub up-named($num)   { return $num if $num <= 0; return up-named($num - 1), $num }
sub down-named($num) { return $num if $num <= 0; return $num, down-named($num - 1) }
sub up-slurpy        { my $num = @_.shift; my $n = $num - 1; return $num if $num <= 0; return up-slurpy($n), $num }
sub down-slurpy      { my $num = @_.shift; my $n = $num - 1; return $num if $num <= 0; return $num, down-slurpy($n) }
law 'each call keeps its own argument and variables', (0 .. 30).list, -> $n {
    my @up = 0 .. $n;
    ('up, named' => alike([up-named($n).flat], @up), 'down, named' => alike([down-named($n).flat], [@up.reverse]),
     'up, @_' => alike([up-slurpy($n).flat], @up), 'down, @_' => alike([down-slurpy($n).flat], [@up.reverse])) };
law 'a variable set before the recursive call is unchanged after it', (0 .. 30).list, -> $n {
    my $ok = True;
    my sub f($k) { my $mine = $k * $k; my @mine = ^$k; f($k - 1) if $k; $ok &&= $mine == $k * $k && @mine == $k }
    f($n);
    $ok };
law 'a block in a recursive sub sees the variables of its own call', (1 .. 12).list, -> $n {
    my @blocks;
    my sub f($k) { @blocks.push: { $k }; f($k - 1) if $k > 1 }
    f($n);
    alike(@blocks.map({ $_() }).List, (1 .. $n).reverse.List) };
law 'two subs may call each other', (0 .. 60).list, -> $n {
    my sub even($k) { $k == 0 ?? True  !! odd($k - 1) }
    my sub odd($k)  { $k == 0 ?? False !! even($k - 1) }
    even($n) === $n %% 2 && odd($n) === !($n %% 2) };
law 'recursion by a variable, &?BLOCK and &?ROUTINE in an anonymous sub', (0 .. 20).list, -> $n {
    my &by-name = -> $k { $k ?? $k + by-name($k - 1) !! 0 };
    my $want = $n * ($n + 1) div 2;
    ('variable' => equal(by-name($n), $want), '&?BLOCK' => equal((-> $k { $k ?? $k + &?BLOCK($k - 1) !! 0 })($n), $want),
     '&?ROUTINE' => equal((sub ($k) { $k ?? $k + &?ROUTINE($k - 1) !! 0 })($n), $want)) };
law 'recursion in a method and in a multi', (0 .. 30).list, -> $n {
    my class C { method f($k) { $k ?? $k + self.f($k - 1) !! 0 } }
    my multi g(0) { 0 }
    my multi g(Int $k) { $k + g($k - 1) }
    my $want = $n * ($n + 1) div 2;
    ('method' => equal(C.f($n), $want), 'multi' => equal(g($n), $want)) };
law 'recursion a thousand calls deep and more', (100, 999, 1000, 3000, 5000), -> $n {
    my sub depth($k) { $k ?? 1 + depth($k - 1) !! 0 }
    equal(depth($n), $n) };
law 'quicksort by recursion sorts', int-lists, -> @l {
    my sub qs(@a) { return () unless @a; my ($p, @r) = @a; (|qs(@r.grep(* < $p)), $p, |qs(@r.grep(* >= $p))) }
    alike(qs(@l).List, @l.sort.List) };

done-laws;
