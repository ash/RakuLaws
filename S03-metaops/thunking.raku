# Laws behind roast/S03-metaops/reduce.t, cross.t, zip.t and reverse.t:
# the operators that may leave an operand alone (&& || ^^ // and their word forms, and xx), under [ ], [\ ], X, Z and R.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# An operand is evaluated where it is needed, so it has to stand in the program itself: every case is a piece of source.
# t(i, v) is v, and notes that operand i was asked for. All cases of a law are compiled together, once.
my @seen;
sub t($i, Mu \v) { @seen.push($i); v }
sub show-it(Mu \r) { r ~~ Iterable && r !~~ Slip && !r.VAR.^name.starts-with('Scalar') ?? '(' ~ r.map(-> Mu \x { x.raku }).join(' ') ~ ')' !! r.raku }
# The cases with what each gave and which operands it asked for: (case, result, asked). Where the whole does not compile, each case is tried by itself.
sub outcomes(@cases) {
    my @out;
    my @code = @cases.map({ "\@seen = (); \@out.push: (show-it(({.<code>})), \@seen.List);" });
    unless try { EVAL @code.join("\n"); True } { @out = (); for @code { @out.push(('does not compile', ())) unless try { EVAL $_; True } } }
    (@cases Z @out).map(-> ($case, $o) { $case.item, |$o }).map(*.item).List
}

# The operators by the rule that each follows, and the rule written out: what a chain gives, and how many operands it took.
my %rule = '&&' => 'and', 'and' => 'and', '||' => 'or', 'or' => 'or', '//' => 'def', 'orelse' => 'def', '^^' => 'xor', 'xor' => 'xor', 'andthen' => 'then';
sub decides($rule, Mu $x) { $rule eq 'and' ?? !$x !! $rule eq 'or' ?? ?$x !! $rule eq 'def' ?? $x.defined !! !$x.defined }
sub chain($rule, @v) {
    if $rule eq 'xor' {
        my @true = @v.grep(?*, :k);
        return @true > 1 ?? ('Nil', @true[1] + 1) !! (@v[@true[0] // * - 1].raku, +@v);
    }
    my $i = (^(@v - 1)).first({ decides($rule, @v[$_]) });
    $i.defined ?? ($rule eq 'then' ?? 'Empty' !! @v[$i].raku, $i + 1) !! (@v[* - 1].raku, +@v)
}
my @values = (0 => 0, 1 => 1, 2 => 2, '""' => '', '"a"' => 'a', 'False' => False, '0.0' => 0.0, 'Any' => Any, 'Int' => Int, 'Nil' => Nil, 'Mu' => Mu, 'Cool' => Cool, 'Failure' => Failure).List;
# Chains of 2 to 5 operands; in half of them all but the last are there to be passed over, so that the last is reached.
my %passed = and => (1, 4).map({ @values[$_] }).List, or => (0, 3, 5, 6, 7, 8, 9).map({ @values[$_] }).List, def => (7, 8, 9, 10, 11, 12).map({ @values[$_] }).List,
             then => (0, 1, 2, 4).map({ @values[$_] }).List, xor => (0, 3, 5, 7).map({ @values[$_] }).List;
my @chains = %rule.keys.sort.map(-> $op { |(^10).map(-> $k { my $n = 2 + rnd(4);
    my @ops = (^$n).map(-> $i { $k %% 2 && $i < $n - 1 ?? one-of(%passed{%rule{$op}}) !! one-of(%rule{$op} eq 'xor' ?? @values.grep(*.key ne 'Nil') !! @values) });
    %( op => $op, rule => %rule{$op}, spelled => @ops.map(*.key).List, values => @ops.map(-> $p { $p.value }).List, noted => (^$n).map({ $_ == $n - 1 || $_ %% 2 }).List ) }) }).List;
sub operands($c) { (^$c<spelled>).map({ $c<noted>[$_] ?? "t($_, $c<spelled>[$_])" !! $c<spelled>[$_] }).join(', ') }
sub asked($c, $n) { (^$n).grep({ $c<noted>[$_] }).List }

law 'a reduction with a short-circuit operator takes operands until it knows, and gives what decided', outcomes(@chains.map({ %( |$_, code => "[{.<op>}] {operands($_)}" ) })), -> $c, $got, $asked {
    my ($want, $n) = chain($c<rule>, $c<values>); ('value' => same-str($got, $want), 'asked' => alike($asked, asked($c, $n))) };
# In the running form every place of the result is the reduction of the operands so far. A chain of andthen ends with the operand that has no value.
law 'the running reduction gives the reduction of each beginning, and takes no more operands than the whole', outcomes(@chains.map({ %( |$_, code => "[\\{.<op>}] {operands($_)}" ) })), -> $c, $got, $asked {
    my $n = chain($c<rule>, $c<values>)[1]; my $then = $c<rule> eq 'then';
    my @want = (1 .. ($then ?? $n !! +$c<values>)).map(-> $k { $then ?? $c<values>[$k - 1].raku !! chain($c<rule>, $c<values>.head($k).List)[0] });
    ('values' => same-str($got, "({@want.join(' ')})"), 'asked' => alike($asked.unique.List, asked($c, $n))) };


# Between two operands. Under X, Z and R the operator is the same, and so is what it leaves alone.
my @binary = (^60).map({ my $op = %rule.keys.sort[$_ % +%rule]; my ($a, $b) = one-of(%rule{$op} eq 'xor' ?? @values.grep(*.key ne 'Nil' | 'Failure') !! @values.grep(*.key ne 'Failure')) xx 2; %( op => $op, rule => %rule{$op}, spelled => ($a.key, $b.key), values => (($a, $b).map({ .value }).List) ) }).List;
law 'X and Z with a short-circuit operator take a right side only when the left does not decide', outcomes(@binary.map(-> $c { |<X Z>.map(-> $m { %( |$c, meta => $m, code => "$c<spelled>[0] $m$c<op> (t(1, $c<spelled>[1]),)" ) }) })), -> $c, $got, $asked {
    my ($want, $n) = chain($c<rule>, $c<values>); ('value' => same-str($got, $want eq 'Empty' ?? '()' !! "($want)"), 'asked' => alike($asked, $n == 2 ?? (1,) !! ())) };
law 'R with a short-circuit operator takes its left side only when the right does not decide', outcomes(@binary.map(-> $c { %( |$c, code => "t(1, $c<spelled>[1]) R$c<op> $c<spelled>[0]" ) })), -> $c, $got, $asked {
    my ($want, $n) = chain($c<rule>, $c<values>); ('value' => same-str($got, $want), 'asked' => alike($asked, $n == 2 ?? (1,) !! ())) };
# The operand that is evaluated late has the other one in $_.
law 'andthen and orelse under X, Z and R set the topic to the other side', outcomes((|('23', '0', '""', '"abc"', '2.5').map({ 'andthen' => $_ }), |<Nil Int Any Cool>.map({ 'orelse' => $_ })).map(-> $p {
    |("$p.value() X$p.key() (t(1, \$_),)", "$p.value() Z$p.key() (t(1, \$_),)", "t(1, \$_) R$p.key() $p.value()").map({ %( want => $p.value, code => $_ ) }) })), -> $c, $got, $asked {
    ('topic' => same-str($got.subst(/^ '(' | ')' $/, '', :g), EVAL($c<want>).raku), 'asked' => alike($asked, (1,))) };
# xx evaluates what it repeats once for every copy, and that stays so under a metaoperator. Each R turns the sides around.
law 'xx under Z, X and R evaluates its left side once for each copy', outcomes((0 .. 4, 9).flat.map(-> $n { |("(t(1, 'a'),) Zxx $n", "((t(1, 'a'),),) Xxx $n", "$n Rxx t(1, 'a')", "t(1, 'a') RRxx $n", "$n RRRxx t(1, 'a')").map({ %( n => $n, code => "($_).flat(:hammer).elems" ) }) })),
    -> $c, $got, $asked { ('copies' => same-str($got, ~$c<n>), 'evaluated' => equal(+$asked, $c<n>)) };
law 'a left side of Zxx or Xxx that is not a list in the program is evaluated once', outcomes((0 .. 4, 9).flat.map(-> $n { |<X Z>.map({ %( n => $n, code => "(t(1, 'a') {$_}xx $n).flat(:hammer).elems" ) }) })), -> $c, $got, $asked { ('copies' => same-str($got, ~$c<n>), 'evaluated' => equal(+$asked, 1)) };
# Two lists under a reduction of Z: each column is a chain of its own.
my @columns = (^60).map(-> $k { my $op = ('&&', '||', 'and', 'or', '//', 'orelse')[$k % 6]; my $n = 1 + rnd(4); %( op => $op, rule => %rule{$op}, top => ((^$n).map({ one-of(@values.head(12)) })).eager.List, bottom => ((^$n).map({ one-of(@values.head(12)) })).eager.List ) }).List;
law '[Zop] takes from the second list only what the first leaves open', outcomes(@columns.map(-> $c { %( |$c, code => "[Z$c<op>] ({$c<top>.map(*.key).join(', ')},), ({$c<bottom>.kv.map(-> $i, $p { "t($i, $p.key())" }).join(', ')},)" ) })), -> $c, $got, $asked {
    my @chain = (^$c<top>).map(-> $i { chain($c<rule>, ($c<top>[$i].value, $c<bottom>[$i].value)).item });
    ('values' => same-str($got, "({@chain.map(*[0]).join(' ')})"), 'asked' => alike($asked.sort.List, @chain.grep(*[1] == 2, :k).List)) };

# The same over an array, where there is nothing to leave alone.
law 'the word forms reduce an array as the symbols do', (^100).map({ (^(1 + rnd(6))).map({ one-of(@values.grep(*.key ne 'Nil')).value }).eager.List }).List, -> $l { my Mu @l = $l.list;
    ('or' => same-str(([or] @l).raku, chain('or', $l)[0]) && same-str(([||] @l).raku, chain('or', $l)[0]), 'and' => same-str(([and] @l).raku, chain('and', $l)[0]) && same-str(([&&] @l).raku, chain('and', $l)[0]),
     'orelse' => same-str(([orelse] @l).raku, chain('def', $l)[0]) && same-str(([//] @l).raku, chain('def', $l)[0]), 'xor' => same-str(([xor] @l).raku, chain('xor', $l)[0]) && same-str(([^^] @l).raku, chain('xor', $l)[0])) };

done-laws;
