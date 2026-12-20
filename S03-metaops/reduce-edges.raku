# Laws behind roast/S03-metaops/reduce.t: reductions of nothing and of one thing, of slips and of lists of lists, by operators
# that compare identity or divide, and the running reductions of X, Z and minmax.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @l = lists-of((-9 .. 9).list, :n(80), :max(6));
my @ne = @l.grep(*.elems).List;
my @words = lists-of(<a b c d k1 k2 k3>, :n(60), :max(4)).grep(*.elems).List;
# The reduction of the first one, the first two and so on.
sub running(@v, &reduce) { (^@v).map({ reduce(@v.head($_ + 1).List) }).List }

law '[div], [%] and [mod] fold from the left', triples-of((1 .. 200).list, (1 .. 12).list, (1 .. 12).list), -> $a, $b, $c { ('div' => same(([div] $a, $b, $c), ($a div $b) div $c), '%' => same(([%] $a * 7, $b + 20, $c), ($a * 7 % ($b + 20)) % $c), 'mod' => same(([mod] $a * 7, $b + 20, $c), ($a * 7 mod ($b + 20)) mod $c)) };

# A chain of identities. The operands are variables, some of them bound to others.
my %chains = EVAL '%(' ~ (^81).map(-> $code { my $src = (^4).map({ <$p $q $r>[$code div 3 ** $_ % 3] }).join(', '); "$code => (-> \$p is rw, \$q is rw, \$r is rw \{ ([=:=] $src), ([!=:=] $src) \})" }).join(', ') ~ ')';
law '[=:=] is true when all the variables are one container, [!=:=] when no two neighbours are', (^81).list, -> $code { my @next = (^4).map({ $code div 3 ** $_ % 3 }).rotor(2 => -1); my ($u, $v, $w) = 1, 1, 1; my ($one, $apart) = %chains{$code}($u, $v, $w);
    same($one, so(@next.map(-> ($a, $b) { $a == $b }).all)) && same($apart, so(@next.map(-> ($a, $b) { $a != $b }).all)) };
law '[=:=] sees a binding',                  [1], -> $ { my ($x, $y); my $before = ([=:=] $x, $y, $x); my $apart = ([!=:=] $x, $y, $x); my $two = ([!=:=] $y, $y, $x); $y := $x; same(([=:=] $x, $x, $x), True) && same($before, False) && same($apart, True) && same($two, False) && same(([=:=] $y, $x, $y), True) };
my @things = (1, 2, 'a', 'b', [1, 2], [1, 2], [1, 2], 1.5).map(*.item).List;
law '[===] and [!===] ask every two neighbours whether they are the same', lists-of(@things, :n(150), :max(4)).grep(*.elems > 1).List, -> $l { my @pairs = $l.list.rotor(2 => -1);
    same(([===] $l.list), so(@pairs.map(-> ($a, $b) { $a === $b }).all)) && same(([!===] $l.list), so(@pairs.map(-> ($a, $b) { !($a === $b) }).all)) && same(([===] 1, 1, 1, 1), True) };

# Nothing and one.
law 'the greatest of nothing is -Inf, the least is Inf; an undefined value is passed over', @l, -> $l { my @with = |$l.list, Any, Any; my @v = (Any, |@with);
    same(([max] ()), -Inf) && same(([min] ()), Inf) && same(([max]()), -Inf) && same(([min]()), Inf) && (!$l || same(([max] @v), $l.max) && same(([min] @v), $l.min)) };
law 'a reduction by a hyper operator of one thing, and of nothing', (-9 .. 9).list, -> $x { alike(([>>+<<], $x), (0, $x)) && same(([>>+<<]), 0) && alike([|[>>+<<] ([1, 2, $x], [3, 4, 5], [6, 7, 8])], [10, 13, $x + 13]) };
law '[^^] of nothing is false',              (1 .. 5).list, -> $n { !([^^] ()) && !([^^] (1 .. $n).grep(* > 9)) };
law 'one string that is no number is refused by a numeric reduction', pairs-of(<+ - * />, ('hello', 'x1', '1x', 'a b', '--')), -> $o, $s { throws-a({ EVAL("[$o] '$s'") }, X::Str::Numeric) };
my class Counted { has $.n; method Numeric { $!n } }
law 'a numeric reduction of one thing makes it a number', (-9 .. 9).list, -> $n { same(([*] Counted.new(:$n)), $n) && same(([+] Counted.new(:$n)), $n) && same(([+] "$n"), $n) && same((reduce &infix:<+>, "$n"), $n) && same(([*] $n), $n) };
law 'a running reduction of one is a list of one, and of any list it is Iterable', @ne, -> $l { ([\~] 'towel') ~~ Iterable && ([\<] $l[0]) ~~ Iterable && alike(([\~] 'towel').List, ('towel',)) && alike(([\<] $l[0]).List, (True,)) && ([\+] $l.list) ~~ Iterable && same(([<] $l[0]), True) };
law 'a running reduction is lazy when its list is', (1 .. 12).list, -> $n { same(([\*] 1 .. *).is-lazy, True) && same(([\*] 1 .. $n).is-lazy, False) && same(([\+] $n .. Inf).is-lazy, True) && same(([\+] (1, 2, $n)).is-lazy, False) };

# How the operands may be given.
law 'slips are operands like the others',    pairs-of(@ne, @ne), -> $p, $q { same(([+] |$p, |$q), $p.sum + $q.sum) && same(([&&] 1, |$q.map(* + 20)), $q.tail + 20) && same(([&&] |0), 0) && same(([-] $p[0], |$q), $p[0] - $q.sum) && same(([~] |$p, 'x', |$q), $p.join ~ 'x' ~ $q.join) };
law '[=>] of a Seq of two is a pair',        pairs-of((1 .. 9).list, <a b c>), -> $a, $b { alike(([=>] ($a, $b).Seq), $a => $b) && alike(([=>] ($a, $b).map(*.self)), $a => $b) && alike(([=>] $a, $b, 1), $a => ($b => 1)) };
law 'running sums of running sums',          @ne, -> $l { my @once = running($l.list, *.sum); alike(([\+] [\+] $l.list).List, running(@once, *.sum)) && alike(([\+] [\+] 1 xx $l).List, (1 .. $l).map({ $_ * ($_ + 1) div 2 }).List) };
law 'an operator that has no meaning with three sides is not a reduction operator', ('leg', 'cmp', '<=>', '..'), -> $o { throws-a({ EVAL "[$o] <a b c>" }, X::Syntax::CannotMeta) };

# Lists of lists.
sub all-joined(@lists) { @lists.reduce(-> $a, $b { $a.map(-> $x { |$b.map(-> $y { ($x, $y).join }) }).List }).List }
sub each-joined(@lists) { (^@lists.map(*.elems).min).map(-> $i { @lists.map(*[$i]).join }).List }
law '[X~] and [Z~] join the elements of all the lists', (|((<a b>, <a b>, <a b>),), |triples-of(@words, @words, @words)).List, -> $p, $q, $r { my @three = $p.List, $q.List, $r.List; alike(([X~] @three).List, all-joined(@three)) && alike(([Z~] @three).List, each-joined(@three)) };
law '[\X~] and [\Z~] give what the first one, two and three lists come to; one list is joined by itself', (|((<a b c>, <1 2 3>, <x y z>),), |triples-of(@words, @words, @words)).List, -> $p, $q, $r { my \a = $p.List; my \b = $q.List; my \c = $r.List;
    ('[\X~] of one' => alike([\X~](a), running(a, { (.join,).Seq }).Seq), '[\Z~] of one' => alike([\Z~](a), running(a, { (.join,).Seq }).Seq), '[\X~] of two' => alike([\X~](a, b), ((a.join,).Seq, all-joined((a, b)).Seq).Seq), '[\Z~] of two' => alike([\Z~](a, b), ((a.join,).Seq, each-joined((a, b)).Seq).Seq),
     '[\X~] of three' => alike([\X~](a, b, c), ((a.join,).Seq, all-joined((a, b)).Seq, all-joined((a, b, c)).Seq).Seq), '[\Z~] of three' => alike([\Z~](a, b, c), ((a.join,).Seq, each-joined((a, b)).Seq, each-joined((a, b, c)).Seq).Seq)) };
sub span($v) { $v.min .. $v.max }
law '[\minmax] gives the range seen so far', (|(((1, 2, 3), (-1, -2, -3), (1, 10, 100)),), |triples-of(@ne, @ne, @ne)).List, -> $p, $q, $r { my \a = $p.List; my \b = $q.List; my \c = $r.List;
    ('type' => [\minmax](a) ~~ Seq && [\minmax](a, b, c) ~~ Seq, 'one' => alike([\minmax]((a)).List, running(a, &span)), 'two' => alike([\minmax](a, b).List, (span(a), span((|a, |b)))), 'three' => alike([\minmax](a, b, c).List, (span(a), span((|a, |b)), span((|a, |b, |c))))) };

done-laws;
