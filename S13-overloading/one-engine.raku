# Laws behind roast/S13-overloading/multiple-signatures.t: one multi with two or more signatures, joined by |.
# The programs are text, as an implementation without them cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my %value = Int => 5, Str => 'a', Rat => 2.5, Bool => True, List => (1, 2), Pair => (a => 1);
my @types = %value.keys.sort.List;
my @few   = (@types X @types).grep({ .[0] ne .[1] && 'Bool' ne .[0] | .[1] }).map(*.List).List;
law 'each of the signatures leads to the one body, and nothing else does', @few, -> $s, $t { my &f = EVAL "my proto f(|) \{*\}; multi f($s \$x) | ($t \$x) \{ 'in ' ~ \$x.raku \}; multi f(\$x) \{ 'other' \}; \&f";
    so @types.grep(* ne 'Bool').map({ f(%value{$_}) eq ($_ eq $s | $t ?? "in " ~ %value{$_}.raku !! 'other') }).all };
law 'there is one body: its state variable counts the calls through all of the signatures', int-lists(:n(30)).map(*.map(* %% 2).List).List, -> $l { my &f = EVAL 'my proto f(|) {*}; multi f(Int $) | (Str $) { state $n = 0; ++$n }; &f'; alike($l.map({ f($_ ?? 1 !! 'a') }).List, (1 .. $l.elems).List) };
law 'so can an operator take its two operands in both orders', pairs-of((^6).list, (^6).list), -> $a, $b { my class B { has $.value }; my class E { has $.value };
    EVAL 'my multi infix:<+>(B $b, E $e) | (E $e, B $b) { $b.value ** $e.value }; (B.new(:value($a)) + E.new(:value($b)), E.new(:value($b)) + B.new(:value($a))) eqv ($a ** $b, $a ** $b)' };
law 'and a postfix of two classes is one sub with one counter', (1, 2, 5), -> $n { my class B { }; my class E { }; alike(EVAL('my multi postfix:<!>(B $x) | (E $x) { state $counter = 0; return ++$counter }; my ($b, $e) = B.new, E.new; (^$n).map({ |($b!, $e!) }).List'), (1 .. 2 * $n).List) };

done-laws;
