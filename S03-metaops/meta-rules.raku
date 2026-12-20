# Laws behind roast/S03-metaops/infix.t, reduce.t, hyper.t and not.t: the rules about mixed and nested metaoperators.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# [^^] and ^^ over every place that false and true operands can take, with each false and each true value that Roast names.
my @shapes = <FFFT TTFTF FFTT TFFT FFTF FFF FF FT TF F FFTTT TTF TFFF TT T TTTT TTFT>;
my @false = (0, '', False, Any, Mu, Nil).List; my @true = (1, -147, pi, True, 'no', 'Bob', '10', 'False', 5, 42).List;
my %chain = EVAL '%(' ~ (1 .. 5).map(-> $n { my $v = (^$n).map({ "\\a$_" }).join(', '); "$n => (-> " ~ (^$n).map({ "Mu \\a$_" }).join(', ') ~ ' { ' ~ (^$n).map({ "a$_" }).join(' ^^ ') ~ ' }, -> ' ~ (^$n).map({ "Mu \\a$_" }).join(', ') ~ ' { [^^] ' ~ (^$n).map({ "a$_" }).join(', ') ~ ' })' }).join(', ') ~ ')';
my @mixes = @shapes.map(-> $s { |(^@true).map(-> $t { |((^@false) xx 1).flat.map(-> $f { ($s, $f, $t).item }) }) }).List;
law '^^ and [^^] give the one true operand, Nil for more than one, and something false for none', @mixes, -> $s, $f, $t { my Mu $no := @false[$f]; my $yes = @true[$t]; my $n = $s.comb('T').elems;
    my $args := $s.comb.map(-> $c { $c eq 'T' ?? $yes !! $no }).List; my &right = -> Mu \r { $n == 1 ?? r === $yes !! $n > 1 ?? r === Nil || !r.defined !! !r };
    ('^^' => right(%chain{$s.chars}[0](|$args)), '[^^]' => right(%chain{$s.chars}[1](|$args))) };

# [-7] is an array with -7 in it: a prefix after the bracket is no reduction.
my @operands = '7', 'x', '$x', '@x';
my @prefixes = (<- + ^ ? ~> X @operands X <1 2>).map(-> ($o, $x, $deep) { ($o, $x, $deep.Int).item }).List;
my %prefixed = EVAL 'my \x = 42; my $x = 42; my @x = 1, 2, 3; %(' ~ @prefixes.map(-> ($o, $x, $deep) { "'$o$x$deep' => (" ~ '[' x $deep ~ $o ~ $x ~ ']' x $deep ~ ", prefix:<$o>($x)).item" }).join(', ') ~ ')';
law 'a prefix operator after [ starts a value: [-7] and [[-7]] are arrays', @prefixes, -> $o, $x, $deep { my ($got, $value) = %prefixed{"$o$x$deep"}.list; alike($got, [$value.list]) && $got ~~ Array && equal(+$got, $o eq '^' ?? ($x eq '7' ?? 7 !! $x eq '@x' ?? 3 !! 42) !! 1) };

law 'hyper on two hashes with different keys warns of nothing', (<bar baz>, <foo baz>, <bar foo>), -> $k, $l { my @w; my %r; { my %l = foo => 1, bar => 2; my %m = $k => 3, $l => 4; %r = %l >>+<< %m; CONTROL { when CX::Warn { @w.push(.message); .resume } } }; equal(+@w, 0) && equal(%r.elems, (<foo bar>, $k, $l).flat.unique.elems) };

my %at = 1 => 1, 2 => 2, 3 => 3, a => 1, b => 2, c => 3;   # the order, written down
law '!before and !after chain with each other', (|triples-of(<a b c>, <a b c>, <a b c>, :n(60)), |triples-of((1, 2, 3), (1, 2, 3), (1, 2, 3), :n(60)), <a b c>, <c a b>, <a c b>, (1, 2, 3), (3, 1, 2), (1, 3, 2)).List, -> $a, $b, $c {
    ('!before !after' => same(($a !before $b !after $c), %at{$a} >= %at{$b} && %at{$b} <= %at{$c}), '!after !before' => same(($a !after $b !before $c), %at{$a} <= %at{$b} && %at{$b} >= %at{$c})) };

done-laws;
