# Laws behind roast/S06-operator-overloading/infix.t and sub.t: operators next to each other
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub infix:<left-pow>($a, $b) is assoc('left') { $a ** $b }
sub infix:<right-pow>($a, $b) is assoc('right') { $a ** $b }
sub infix:<non-pow>($a, $b) is assoc('non') { $a ** $b }
sub infix:<same-as>($a, $b) is assoc('chain') { $a eq $b }
my @small = ((6, 4, 2), |triples-of((0 .. 4).list, (0 .. 4).list, (0 .. 3).list, :n(100))).List;
law 'assoc: from the left, from the right, only in parentheses, or as a chain', @small, -> $a, $b, $c { ('left' => equal(($a left-pow $b left-pow $c), ($a ** $b) ** $c), 'right' => equal(($a right-pow $b right-pow $c), $a ** ($b ** $c)), 'non' => equal((($a non-pow $b) non-pow $c), ($a ** $b) ** $c) && equal(($a non-pow $b), $a ** $b), 'chain' => ($a same-as $b same-as $c) === ($a == $b && $b == $c)) };
my @asked;
sub infix:<==⨧>($a, $b) { @asked.push: "$a $b"; so $a == $b + 2 }
sub infix:<is-eq⨧>($a, $b) is equiv(&infix:<==>) { @asked.push: "$a $b"; so $a == $b + 2 }
law 'an operator of ones own does not chain by itself, not even at the level of ==', @small, -> $a, $b, $c { my $step = $a == $b + 2; @asked = (); my $plain = $a ==⨧ $b ==⨧ $c; my @plain = @asked; @asked = (); my $equiv = $a is-eq⨧ $b is-eq⨧ $c; my @want = "$a $b", "$step $c"; ('plain' => $plain === ($step == $c + 2), 'equiv' => $equiv === ($step == $c + 2), 'calls' => alike(@plain, @want) && alike(@asked, @want)) };

done-laws;
