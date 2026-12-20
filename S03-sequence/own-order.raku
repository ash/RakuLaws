# Laws behind roast/S03-sequence/nonnumeric.t: sequences of objects whose order and equality the program itself declares.
# The dots ask infix:<cmp> and infix:<eqv> as they are seen where the sequence is written.
# The class Alternating of the test goes from A0 to A-1 and back to A0, against what the test wants of it; the one here
# changes the sign and goes on, A0 A-1 A2 A-3 A4, and A-9 A8 A-7 down.
# Every sequence is cut off, as without these operators it has no end.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my class Alternating { has Int $.val; method Str { 'A' ~ $!val }; method step($by) { self.new(val => ($!val < 0 ?? 1 !! -1) * ($!val.abs + $by)) }; method succ { self.step(1) }; method pred { self.step(-1) } }
my class Periodic { has Int $.val; method Str { 'P' ~ $!val }; method succ { self.new(val => ($!val >= 2 ?? 0 !! $!val + 1)) }; method pred { self.new(val => ($!val <= 0 ?? 2 !! $!val - 1)) } }
my sub a($v) { Alternating.new(val => $v) }
my sub p($v) { Periodic.new(val => $v) }
my multi infix:<cmp>(Alternating $x, Alternating $y) { abs($x.val) cmp abs($y.val) }
my multi infix:<cmp>(Alternating $x, Int $n) { abs($x.val) cmp abs($n) }
my multi infix:<eqv>(Alternating $x, Alternating $y) { abs($x.val) eqv abs($y.val) }
my multi infix:<eqv>(Alternating $x, Int $n) { abs($x.val) eqv abs($n) }
my multi infix:<cmp>(Periodic $x, Periodic $y) { $x.val cmp $y.val }
my multi infix:<cmp>(Periodic $x, Int $n) { $x.val cmp $n }
my multi infix:<eqv>(Periodic $x, Periodic $y) { $x.val eqv $y.val }
my multi infix:<eqv>(Periodic $x, Int $n) { $x.val eqv $n }
my sub steps($from, $to) { my @s = a($from); @s.push(abs($from) < abs($to) ?? @s[*-1].succ !! @s[*-1].pred) while abs(@s[*-1].val) != abs($to); @s.map(*.Str).join(' ') }
my sub told(@s) { @s.head(25).map(*.Str).join(' ') }
my @ends = ((0, 4), (-9, 4), (-9, -4), (2, 7), (5, 0), |(1 .. 9 X 1 .. 9).map(*.List).grep({ .[0] != .[1] }).head(20)).List;

law 'the sequence goes by succ or by pred until the end, as the order of the class says', @ends, -> $f, $t { ('to an object' => same-str(told(a($f) ... a($t)), steps($f, $t)), 'to a number' => same-str(told(a($f) ... $t), steps($f, $t))) };
law 'and ...^ leaves the end out', @ends, -> $f, $t { same-str(told(a($f) ...^ $t), steps($f, $t).words.head(*-1).join(' ')) };
law 'with a closure it goes on until the end is reached or passed', ((2, 10), (2, 9), (1, 9), (0, 8)), -> $f, $t { same-str(told(a($f), { $_.succ.succ } ... $t), ($f, $f + 2 ...^ * > $t).map('A' ~ *).join(' ')) };
law 'without an end it goes on by succ', (0 .. 6).list, -> $f { same-str((a($f) ... *)[^5].map(*.Str).join(' '), (^5).map({ 'A' ~ ($_ %% 2 ?? $f + $_ !! -$f - $_) }).join(' ')) };
law 'objects that go round: an end that is never reached, above or below, gives the round again and again', (0 .. 2).list, -> $f { ('above' => same-str((p($f) ... 5)[^7].map(*.Str).join(' '), (^7).map({ 'P' ~ ($f + $_) % 3 }).join(' ')), 'below' => same-str((p($f) ... -1)[^7].map(*.Str).join(' '), (^7).map({ 'P' ~ ($f - $_) % 3 }).join(' '))) };
law 'and an end inside the round is an end', ((0, 2), (2, 0), (0, 1), (1, 2), (2, 1), (1, 0)), -> $f, $t { my @want = ($f ... $t).map('P' ~ *); ('...' => same-str(told(p($f) ... $t), @want.join(' ')), '...^' => same-str(told(p($f) ...^ $t), @want.head(*-1).join(' '))) };

done-laws;
