# Laws behind roast/S03-sequence/basic.t, misc.t, nonnumeric.t, arity0.t, arity-2-or-more.t and limit-arity-2-or-more.t:
# what sequences written out in the program give, term by term, over tables of sequences and their terms.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A case is the sequence as written, code that makes it, how many terms to ask for at most (one more than it has, when it ends), and the terms.
sub terms(&code, $n) { code().head($n).map(*.Str).join(', ') }

my @counted = ('1 ... 1', { 1  ...  1 }, 3, '1'), ("'a' ... 'a'", { 'a'  ...  'a' }, 3, 'a'), ('1 ... 5', { 1 ... 5 }, 9, '1, 2, 3, 4, 5'), ('1 ... -3', { 1 ... -3 }, 9, '1, 0, -1, -2, -3'), ('1, 3 ... 9', { 1, 3 ... 9 }, 9, '1, 3, 5, 7, 9'), ('1, 0 ... -3', { 1, 0 ... -3 }, 9, '1, 0, -1, -2, -3'),
    ('1, 3, 5 ... 9', { 1, 3, 5 ... 9 }, 9, '1, 3, 5, 7, 9'), ('1, 3, 9 ... 81', { 1, 3, 9 ... 81 }, 9, '1, 3, 9, 27, 81'), ('81, 27, 9 ... 1', { 81, 27, 9 ... 1 }, 9, '81, 27, 9, 3, 1'),
    ('1 ... 5.5', { 1 ... 5.5 }, 10, '1, 2, 3, 4, 5'), ('1 ... -3.5', { 1 ... -3.5 }, 10, '1, 0, -1, -2, -3'), ('1, 3 ... 10', { 1, 3 ... 10 }, 10, '1, 3, 5, 7, 9'), ('1, 0 ... -3.5', { 1, 0 ... -3.5 }, 10, '1, 0, -1, -2, -3'), ('1, 3, 5 ... 10', { 1, 3, 5 ... 10 }, 10, '1, 3, 5, 7, 9'),
    ('1, 3, 9 ... 100', { 1, 3, 9 ... 100 }, 10, '1, 3, 9, 27, 81'), ('81, 27, 9 ... 8/9', { 81, 27, 9 ... 8/9 }, 10, '81, 27, 9, 3, 1'),
    ('1, 3 ... *', { 1, 3 ... * }, 5, '1, 3, 5, 7, 9'), ('1, 0 ... *', { 1, 0 ... * }, 5, '1, 0, -1, -2, -3'), ('1, 3, 5 ... *', { 1, 3, 5 ... * }, 5, '1, 3, 5, 7, 9'), ('8, 7, 6 ... *', { 8, 7, 6 ... * }, 5, '8, 7, 6, 5, 4'), ('1, 3, 9 ... *', { 1, 3, 9 ... * }, 5, '1, 3, 9, 27, 81'), ('81, 27, 9 ... *', { 81, 27, 9 ... * }, 5, '81, 27, 9, 3, 1'),
    ("'c', 'c' ... *", { 'c', 'c' ... * }, 10, 'c, c, c, c, c, c, c, c, c, c'), ("'c', 'c', 'c' ... *", { 'c', 'c', 'c' ... * }, 10, 'c, c, c, c, c, c, c, c, c, c'), ('1, 1 ... *', { 1, 1 ... * }, 10, '1, 1, 1, 1, 1, 1, 1, 1, 1, 1'), ('1, 1, 1 ... *', { 1, 1, 1 ... * }, 10, '1, 1, 1, 1, 1, 1, 1, 1, 1, 1'),
    ('1 ...^ 5', { 1 ...^ 5 }, 9, '1, 2, 3, 4'), ('1 ...^ -3', { 1 ...^ -3 }, 9, '1, 0, -1, -2'), ('1 ...^ 5.5', { 1 ...^ 5.5 }, 9, '1, 2, 3, 4, 5'), ('1 … 10', { 1 … 10 }, 19, '1, 2, 3, 4, 5, 6, 7, 8, 9, 10'), ('1 …^ 10', { 1 …^ 10 }, 19, '1, 2, 3, 4, 5, 6, 7, 8, 9'), ('1...^*', { 1...^* }, 10, '1, 2, 3, 4, 5, 6, 7, 8, 9, 10'),
    ('1 ... 5 ... 10', { 1 ... 5 ... 10 }, 19, '1, 2, 3, 4, 5, 6, 7, 8, 9, 10'), ('infix:<...>(1; 5; 10)', { infix:<...>(1; 5; 10) }, 19, '1, 2, 3, 4, 5, 6, 7, 8, 9, 10');
law 'a sequence counts, adds or multiplies on from the terms given, up to its end', @counted, -> $src, &code, $n, $want { same-str(terms(&code, $n), $want) };

my @generated = ('1, { $_ + 2 } ... 9', { 1, { $_ + 2 } ... 9 }, 9, '1, 3, 5, 7, 9'), ('1, *+2 ... 9', { 1, *+2 ... 9 }, 9, '1, 3, 5, 7, 9'), ('1, { $_ - 2 } ... -7', { 1, { $_ - 2 } ... -7 }, 9, '1, -1, -3, -5, -7'), ('1, 3, 5, { $_ + 2 } ... 13', { 1, 3, 5, { $_ + 2 } ... 13 }, 9, '1, 3, 5, 7, 9, 11, 13'),
    ('1, { -$_ } ... 1', { 1, { -$_ } ... 1 }, 5, '1'), ('1, { $_ + 2 } ...^ 9', { 1, { $_ + 2 } ...^ 9 }, 9, '1, 3, 5, 7'), ('{ 3+2; } ... *', { ({ 3+2; } ... *) }, 5, '5, 5, 5, 5, 5'),
    ('1, { $_ + 2 } ... *', { 1, { $_ + 2 } ... * }, 5, '1, 3, 5, 7, 9'), ('1, *+2 ... *', { 1, *+2 ... * }, 5, '1, 3, 5, 7, 9'), ('1, { $_ - 2 } ... *', { 1, { $_ - 2 } ... * }, 5, '1, -1, -3, -5, -7'), ('1, 3, 5, { $_ + 2 } ... *', { 1, 3, 5, { $_ + 2 } ... * }, 7, '1, 3, 5, 7, 9, 11, 13'),
    ('1, { -$_ } ... *', { 1, { -$_ } ... * }, 5, '1, -1, 1, -1, 1'), ('False, &prefix:<!> ... *', { False, &prefix:<!> ... * }, 6, 'False, True, False, True, False, True'), ('False, { !$_ } ... *', { False, { !$_ } ... * }, 6, 'False, True, False, True, False, True'), ('1, +* ... *', { 1, +* ... * }, 5, '1, 1, 1, 1, 1'), ("'c', \{ \$_ } ... *", { 'c', { $_ } ... * }, 10, 'c, c, c, c, c, c, c, c, c, c'),
    ('1, 2, &[+] ... 8', { 1,2,&[+] ... 8 }, 9, '1, 2, 3, 5, 8'), ('1, 1, &[+] ... *', { 1, 1, &[+] ... * }, 10, '1, 1, 2, 3, 5, 8, 13, 21, 34, 55'), ('1, 1, { $^a + $^b } ... *', { 1, 1, { $^a + $^b } ... * }, 6, '1, 1, 2, 3, 5, 8'), ('1, 1, &infix:<+> ... *', { 1, 1, &infix:<+> ... * }, 6, '1, 1, 2, 3, 5, 8'), ('0, 1, { $^a + $^b } ... *', { 0, 1, { $^a + $^b } ... * }, 7, '0, 1, 1, 2, 3, 5, 8'),
    ('1, 2 ... *>=5', { 1, 2 ... *>=5 }, 9, '1, 2, 3, 4, 5'), ('1, 2 ... *>5', { 1, 2 ... *>5 }, 9, '1, 2, 3, 4, 5, 6'), ('1, 2 ...^ *>=5', { 1, 2 ...^ *>=5 }, 9, '1, 2, 3, 4'), ('1, 2 ...^ *>5', { 1, 2 ...^ *>5 }, 9, '1, 2, 3, 4, 5'),
    ('8, */2 ... (*-*).abs < 2', { 8,*/2 ... (*-*).abs < 2 }, 9, '8, 4, 2, 1'), ('8, */2 ...^ (*-*).abs < 2', { 8,*/2 ...^ (*-*).abs < 2 }, 9, '8, 4, 2'),
    ('1, 2, sub {[*] @_[*-1], @_ + 1} ... 720', { 1, 2, sub {[*] @_[*-1], @_ + 1} ... 720 }, 9, '1, 2, 6, 24, 120, 720'), ("|<a b>, \{ .succ } ... *", { |<a b>, { .succ } ... * }, 7, 'a, b, c, d, e, f, g');
law 'a sequence goes on with its generator, up to its end', @generated, -> $src, &code, $n, $want { same-str(terms(&code, $n), $want) };

my @lettered = ("'a' ... 'g'", { 'a'  ... 'g' }, 9, 'a, b, c, d, e, f, g'), ("'z' ... 'a'", { 'z' ... 'a' }, 10, 'z, y, x, w, v, u, t, s, r, q'), ("<z y> ... 'a'", { <z y> ... 'a' }, 10, 'z, y, x, w, v, u, t, s, r, q'), ("<z y m> ... 'a'", { <z y m> ... 'a' }, 10, 'z, y, m, l, k, j, i, h, g, f'),
    ("'x' ... 'z'", { 'x' ... 'z' }, 9, 'x, y, z'), ("'1a', '1b' ... '1e'", { '1a', '1b' ... '1e' }, 9, '1a, 1b, 1c, 1d, 1e'), ("'.' ... '0'", { '.' ... '0' }, 9, './0'.comb.join(', '));
law 'a sequence of strings steps from one to the other', @lettered, -> $src, &code, $n, $want { same-str(terms(&code, $n), $want) && same(code().head.WHAT, Str) };
law "all the characters from 'A' to 'z', all the numbers to 100, all the truth values: how many and of what kind", [1], -> $ { my @a = 1, 2, 3 ... 100; ('A to z' => same(('A' ... 'z').elems, 58) && same-str(('A' ... 'z').join, (65 .. 122).map(*.chr).join), '1 to 100' => same(@a.elems, 100) && same(@a.grep(Int).elems, 100) && same(@a[99], 100),
    'Bool' => same((False, &prefix:<!> ... *).[^10].grep(Bool).elems, 10) && same((False, { !$_ } ... *).[^10].grep(Bool).elems, 10), '(1,2,4...*)[10]' => same((1,2,4...*)[10], 1024)) };

# Generators and ends that remember.
law '1, 1/2, 1/3 ... as Rats, by one over one more', (1 .. 9).list, -> $n { my @want = (1, |(2 .. $n + 4).map({ 1 / $_ })); my $end = 1 / ($n + 4); alike((1, { 1 / ((1 / $_) + 1) } ... $end).List, @want.List) && alike((1, { 1 / ((1 / $_) + 1) } ... *).[^($n + 4)], @want.List) };
law 'a generator of no arguments runs until it gives the end, which comes last and once', lists-of((1, 3, 4, 'x'), :n(60), :max(9)), -> $l { my @give = |$l, 2, 1, 2; my $i = 0; my @s = { @give[$i++] } ... 2; alike(@s.List, (|$l, 2)) && same($i, $l.elems + 1) };
law 'a generator of no arguments is run as often as terms are asked for', lists-of((1 .. 6).list, :n(40), :max(20)).grep(*.elems).List, -> $l { my $i = 0; my @s = ({ $l[$i++] } ... *).[^$l.elems]; alike(@s.List, $l.List) };
law 'primes and factorials from all the terms so far', [1], -> $ { my sub nextprime(*@prev) { my $c = @prev[*-1]; Nil while ++$c % any(@prev) == 0; $c }; alike((2, &nextprime ... 13).List, (2, 3, 5, 7, 11, 13)) && alike((1, 2, sub {[*] @_[*-1], @_ + 1} ... 720).List, (1, 2, 6, 24, 120, 720)) };
law 'an end of three arguments may look at how the terms bend', [1], -> $ { my $i = -5; my @in = { ++$i; $i**3-9*$i } ... { ($^a-$^b) > ($^b-$^c) }; my $j = -5; my @ex = { ++$j; $j**3-9*$j } ...^ { ($^a-$^b) > ($^b-$^c) }; ('...' => alike(@in.List, (-28, 0, 10, 8, 0, -8, -10)), '...^' => alike(@ex.List, (-28, 0, 10, 8, 0, -8))) };
law 'a generator of two arguments with one term to start with is told what is missing', (0, 1, -100, 'a'), -> $a { my $e = exception-of({ ($a, *+* ... * )[^20] }); $e.defined && so $e.message ~~ /'Too few positionals passed' .+ 'expected 2 arguments but got 1'/ };
law 'a generator whose parameter refuses the last term dies with X::TypeCheck::Binding', (1, 2, 3), -> $a { my sub f(Int $n) { $n > 3 ?? 'liftoff!' !! $n + 1 }; throws-a({ my $s = (($a, &f ... *)[^8]).join(' '); $s.chars }, X::TypeCheck::Binding) && same-str(($a, &f ... *)[^(5 - $a)].join(' '), (|($a .. 4), 'liftoff!').head(5 - $a).join(' ')) };

# What is refused.
law 'three numbers with no rule: X::Sequence::Deduction, which names them', ((1, 2, 5), (1, 2, 6), (3, 4, 9), (0, 1, 5), (2, 3, 1)), -> $l { my $from = $l.join(','); my sub told(&c) { my $e = exception-of(&c); $e ~~ X::Sequence::Deduction && same-str($e.from, $from) }; ('[0] of an end' => told({ (|$l ... 100)[0] }), '[5] of none' => told({ (|$l ... *)[5] }), 'as a string' => told({ ~(|$l ... *)[5] })) };
law 'a comma before the dots makes them no sequence', ('1, 2, 3, ... 5', '(1, 2, ... 3)[2]', "('a', 'b', ... 'e')", '(1, ... *)[1]'), -> $src { throws-a({ EVAL $src }, Exception) && throws-a({ my $s = EVAL $src; ~$s }, Exception) };

# Terms that are lists and objects.
law 'a sequence of sequences: zipped, indexed, rotated', [1], -> $ { ('zipped' => same-str(~((1 ... *) Z~ ('a' ... 'z')).[^5], '1a 2b 3c 4d 5e'), 'a Seq' => same((<a b c>, *.reverse ... *)[5].List.join(' '), 'c b a') && (<a b c>, *.reverse ... *)[5] ~~ Seq && same-str((<a b c>, *.reverse ... *)[4].join(' '), 'a b c')) };
law 'a generator may give an Array, which stays one', pairs-of((-3 .. 3).list, (1 .. 5).list), -> $a, $d { my @a = $[$a, $a + 1], { $[.[0] + $d, .[1] + $d] } ... *; @a[1] ~~ Array && @a[4] ~~ Array && same-str(@a[1].join('_'), "{$a + $d}_{$a + 1 + $d}") && alike(@a[4], [$a + 4 * $d, $a + 1 + 4 * $d]) };
law 'rows of the unit matrix: the end looks inside a term, and the first stays the Array it was', (1 .. 7).list, -> $n { my @m = $[1, |(0 xx $n - 1)], *.rotate(-1).list ... *[*-1] == 1; same(@m.elems, $n) && @m[0] ~~ Array && so((1 ..^ $n).map({ @m[$_] ~~ List && @m[$_] !~~ Array }).all) && same-str([$[1, |(0 xx $n - 1)], *.rotate(-1).list ... *[*-1] == 1].raku, [[1, |(0 xx $n - 1)], |(1 ..^ $n).map(-> $i { (^$n).map({ +($_ == $i) }).List })].raku) };
my class Fixed { has $.v; method succ { Fixed.new(v => $!v + 1) }; method pred { Fixed.new(v => $!v - 1) } }
law 'the same object twice goes on for ever as that object', (0, 5, -3), -> $v { my $o = Fixed.new(:$v); alike(($o, $o ... *)[^5].map(*.v).List, ($v xx 5).List) };

# Laziness.
law 'is-lazy: endless with * as the end, else not; nothing is computed to find out', [1], -> $ { my $ran = 0;
    ('1,2,3 ... *' => same((1,2,3 ... *).is-lazy, True), "'a' ... *" => same(('a' ... *).is-lazy, True), '{rand} ... *' => same(({rand} ... *).is-lazy, True), '1,2,3 ... 10' => same((1,2,3 ... 10).is-lazy, False), "'a' ... 'z'" => same(('a' ... 'z').is-lazy, False),
     'a block that would die' => same((0, { $_ == 1 ?? die('ouch!') !! $_ + 1 } ... 99999).is-lazy, False), 'a block that counts' => same((0, { $ran++; $_ + 1 } ... 99999).is-lazy, False) && $ran < 1000) };

# Objects of a class of one's own that count by succ and pred and compare by their strings.
my class Alternating { has Int $.val; method Str { 'A' ~ $.val }; method succ { Alternating.new(val => -($.val + 1)) }; method pred { Alternating.new(val => -($.val - 1)) } }
my class Periodic { has Int $.val; method Str { 'P' ~ $.val }; method succ { Periodic.new(val => ($.val >= 2 ?? 0 !! $.val + 1)) }; method pred { Periodic.new(val => ($.val <= 0 ?? 2 !! $.val - 1)) } }
law 'two equal objects of a class begin a constant sequence, two that differ go on by succ or by pred', (0, 1, 2), -> $n { my $a = { Alternating.new(val => $^v) }; my $p = { Periodic.new(val => $^v) };
    ('equal' => same-str(($a($n), $a($n) ... *)[^5].join(' '), ("A$n" xx 5).join(' ')), 'succ' => same-str(($p(0), $p(1) ... *)[^7].join(' '), 'P0 P1 P2 P0 P1 P2 P0'), 'pred' => same-str(($p(2), $p(1) ... *)[^7].join(' '), 'P2 P1 P0 P2 P1 P0 P2'), 'to an end' => same-str(($p(0), *.succ ... *.val == 2).join(' '), 'P0 P1 P2'), 'up to an end' => same-str(($p(2), *.pred ...^ *.val == 0).join(' '), 'P2 P1')) };

done-laws;
