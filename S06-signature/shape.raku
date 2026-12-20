# Laws behind roast/S06-signature/shape.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Shapes of arrays to pass; the empty one is an ordinary array without a shape.
my @shapes = ((), (2,), (3,), (4,), (3, 2), (4, 4), (4, 3), (3, 4), (4, 4, 3), (3, 3, 3), (2, 2), (3, 3), (4, 5), (5, 4), (4, 4, 4), (1,)).map(*.item).eager.List;
sub made(@shape) { @shape ?? Array.new(:shape(@shape.List)) !! Array.new }
my sub one(@a[3])         { 1 }
my sub two(@a[4, 4])      { 1 }
my sub any-one(@a[*])     { 1 }
my sub any-two(@a[*, *])  { 1 }
my sub part(@a[4, *])     { 1 }
my sub given($n, @a[$n])  { 1 }
sub takes(&f, |c) { !exception-of({ f(|c) }).defined }

law 'a shaped parameter takes arrays declared with that shape; * stands for any size of one dimension', @shapes, -> @s {
    my $a = made(@s);
    ('[3]' => takes(&one, $a) === ?(@s eqv (3,)), '[4,4]' => takes(&two, $a) === ?(@s eqv (4, 4)), '[*]' => takes(&any-one, $a) === (@s <= 1),
     '[*,*]' => takes(&any-two, $a) === (@s == 2), '[4,*]' => takes(&part, $a) === (@s == 2 && @s[0] == 4)) };
law 'the shape may come from an earlier parameter', pairs-of((2, 3, 4, 5), @shapes, :n(60)), -> $n, @s {
    takes(&given, $n, made(@s)) === ?(@s eqv ($n,)) };
law 'what is in the array does not matter, only its declared shape', (0 .. 5).list, -> $n {
    ('unshaped' => !takes(&one, [1 .. $n]), '[*]' => takes(&any-one, [1 .. $n])) };
law 'the elements are there under the parameter', (1 .. 6).list, -> $n {
    my sub f(@a[$n]) { @a.List }
    my @b[$n] = 1 .. $n;
    alike(f(@b), (1 .. $n).List) };

law 'it is the declared shape that counts, not the elements that happen to be there', ((Array.new(1, 2, 3), Array.new([1 .. 4], [1 .. 4]), Array.new()).map(*.item).List), -> $a {
    ('[3]' => !takes(&one, $a), '[4,4]' => !takes(&two, $a), '[*]' => takes(&any-one, $a), '[*,*]' => !takes(&any-two, $a), '[4,*]' => !takes(&part, $a)) };
law 'a shape from an earlier parameter: a number, or * for any size', ((3, (3,), True), (Whatever.new, (3,), True), (4, (3,), False), (4, (), False), (4, (4, 3), False), (Whatever.new, (3, 3), False)), -> $n, @s, $want {
    takes(&given, $n, made(@s)) === $want };

done-laws;
