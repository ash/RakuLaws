# Laws behind roast/S06-operator-overloading/workout.t: vectors with the operators of arithmetic
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my class Vector {
    has @.c;
    method of(*@c) { self.new(c => @c) }
    method abs     { sqrt([+] @!c »*« @!c) }
    method raku    { "<{@!c.join(' ')}>" }
}
multi infix:<+>(Vector $a, Vector $b)  { Vector.new(c => $a.c »+« $b.c) }
multi infix:<->(Vector $a, Vector $b)  { Vector.new(c => $a.c »-« $b.c) }
multi prefix:<->(Vector $a)            { Vector.new(c => 0 «-« $a.c) }
multi infix:<*>(Vector $a, Real $b)    { Vector.new(c => $a.c »*» $b) }
multi infix:<*>(Real $a, Vector $b)    { Vector.new(c => $a «*« $b.c) }
multi infix:</>(Vector $a, Real $b)    { Vector.new(c => $a.c »/» $b) }
multi infix:<==>(Vector $a, Vector $b) { $a.c eqv $b.c || [&&] $a.c Z== $b.c }
sub infix:<⋅>(Vector $a, Vector $b) is equiv(&infix:<*>) { [+] $a.c »*« $b.c }

# Equal as vectors, by the == above.
sub agree($got, $want) { $got == $want or Mismatch.new(:$got, :$want, how => 'by the == of vectors') }

# Rats of small denominators, so that every law is exact.
my @q       = (^60).map({ (rnd(41) - 20) / (1 + rnd(4)) }).eager.List;
my @vectors = (^60).map({ Vector.of((^3).map({ one-of(@q) }).eager) }).eager.List;
my @two     = pairs-of(@vectors, @vectors, :n(120));
my @three   = triples-of(@vectors, @vectors, @vectors, :n(120));
my @scaled  = triples-of(@q, @vectors, @vectors, :n(120));
my $zero    = Vector.of(0, 0, 0);

law 'vectors form a group under +', @three, -> $u, $v, $w {
    ('commutative' => agree($u + $v, $v + $u), 'associative' => agree(($u + $v) + $w, $u + ($v + $w)), 'zero' => agree($u + $zero, $u), 'inverse' => agree($u + -$u, $zero), 'minus' => agree($u - $v, $u + -$v)) };
law 'multiplying by a number distributes', @scaled, -> $k, $u, $v {
    ('over +' => agree($k * ($u + $v), $k * $u + $k * $v), 'either side' => agree($k * $u, $u * $k), 'precedence' => agree($u + $v * $k, $u + ($v * $k)), 'division' => $k == 0 || agree(($u * $k) / $k, $u)) };
law 'the dot product is symmetric and linear', @scaled, -> $k, $u, $v {
    ('symmetric' => equal($u ⋅ $v, $v ⋅ $u), 'linear' => equal(($k * $u) ⋅ $v, $k * ($u ⋅ $v)), 'length' => near(($u ⋅ $u).sqrt, $u.abs)) };
law 'the triangle inequality', @two, -> $u, $v { ($u + $v).abs <= $u.abs + $v.abs + 1e-9 };
law 'assignment forms are the operator and an assignment', @scaled, -> $k, $u, $v {
    ('+=' => agree(do { my $x = $u; $x += $v; $x }, $u + $v), '-=' => agree(do { my $x = $u; $x -= $v; $x }, $u - $v), '*=' => agree(do { my $x = $u; $x *= $k; $x }, $u * $k),
     '*= from a number' => agree(do { my $x = $k; $x *= $u; $x }, $k * $u), '⋅=' => equal(do { my $x = $u; $x ⋅= $v; $x }, $u ⋅ $v)) };
law 'R turns the operands round', @scaled, -> $k, $u, $v { ('R-' => agree($u R- $v, $v - $u), 'R*' => agree($u R* $k, $k * $u), 'R/' => $k == 0 || agree($k R/ $u, $u / $k), 'R⋅' => equal($u R⋅ $v, $u ⋅ $v)) };
law 'a reduction of vectors', lists-of(@vectors, :n(40), :max(6)).grep(*.elems > 2).list, -> @l {
    ('[+]' => agree(([+] @l), Vector.of((^3).map(-> $i { @l.map(*.c[$i]).sum }))), '[-]' => agree(([-] @l), @l[0] - @l.skip.reduce({ $^a + $^b })), '.reduce' => agree(@l.reduce(&infix:<+>), [+] @l)) };
law 'hyperoperators reach the vectors in a list', lists-of(@vectors, :n(40), :max(5)).grep(*.elems).list, -> @l {
    ('»*» 2 is »+«' => ([&&] ((@l »*» 2) Z== (@l »+« @l))), '«*«' => ([&&] ((2 «*« @l) Z== (@l »+« @l))), '»⋅«' => alike((@l »⋅« @l).List, @l.map({ $_ ⋅ $_ }).List), 'Z+' => ([&&] ((@l Z+ @l) Z== (@l »*» 2))),
     '».abs' => alike(@l».abs.List, @l.map(*.abs).List)) };

done-laws;
