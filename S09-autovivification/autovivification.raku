# Laws behind roast/S09-autovivification/autovivification.t and autoincrement.t
# Not covered: that binding to a missing element creates it (Roast asks for it, and marks it todo for Rakudo); &New::Package::foo, which is about names
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A path is a list of steps: an Int steps into an array, a Str into a hash.
sub step(Int $kind) { $kind ?? rnd(4) !! one-of(<a b c key>) }
my @paths = (^200).map({ (^(1 + rnd(3))).map({ step(rnd(2)) }).eager.List.item }).List;
my @long  = (^120).map({ (^(1 + rnd(5))).map({ step(rnd(2)) }).eager.List.item }).List;

# What an assignment to a path in an empty variable must build, made from the inside out.
sub built(@path, $v) { my $x = $v; for @path.reverse -> $k { my $in = $x; if $k ~~ Int { my @a; @a.push(Any) for ^$k; @a.push($in); $x = @a } else { my %h; %h{$k} = $in; $x = %h } }; $x }

# For each pattern of up to three steps, and each way of writing, a routine that does it to an empty
# variable with subscripts written out: $s[@p[0]]{@p[1]} = $v. It gives back the variable and the result.
sub pattern(@path) { @path.map({ $_ ~~ Int ?? 'i' !! 'h' }).join }
my @patterns = <i h>, (<i h> X~ <i h>), (<i h> X~ <i h> X~ <i h>);
@patterns = @patterns.map(*.Slip);
sub subscripts($pattern) { $pattern.comb.kv.map(-> $n, $c { $c eq 'i' ?? "[\@p[$n]]" !! '{@p[' ~ $n ~ ']}' }).join }
my %ways = 'read' => ['my $r = ', ''], '=' => ['my $r = (', ' = $v)'], 'push' => ['my $r = ', '.push(|$v)'], 'append' => ['my $r = ', '.append(|$v)'], 'unshift' => ['my $r = ', '.unshift(|$v)'],
    'prepend' => ['my $r = ', '.prepend(|$v)'], 'sub push' => ['my $r = push ', ', |$v'], 'sub unshift' => ['my $r = unshift ', ', |$v'], 'x++' => ['my $r = ', '++'], '++x' => ['my $r = ++', ''], 'x--' => ['my $r = ', '--'], '--x' => ['my $r = --', ''],
    '+=' => ['my $r = (', ' += $v)'], '-=' => ['my $r = (', ' -= $v)'], '*=' => ['my $r = (', ' *= $v)'], '~=' => ['my $r = (', ' ~= $v)'], '//=' => ['my $r = (', ' //= $v)'], '||=' => ['my $r = (', ' ||= $v)'],
    'max=' => ['my $r = (', ' max= $v)'], '&&=' => ['my $r = (', ' &&= $v)'], ':exists' => ['my $r = ', ':exists'], ':delete' => ['my $r = ', ':delete'];
my @names = %ways.keys.sort;
my %do = (@names X @patterns).map(-> ($way, $pattern) { "$way $pattern" }).List Z=> EVAL('(' ~ (@names X @patterns).map(-> ($way, $pattern) {
    'sub (@p, $v, $s is copy = Any) { ' ~ %ways{$way}[0] ~ '$s' ~ subscripts($pattern) ~ %ways{$way}[1] ~ '; ($s, $r) }' }).join(', ') ~ ')');
sub made($way, $p, $v = Any, |c) { %do{"$way {pattern($p)}"}($p, $v, |c)[0] }
sub gave($way, $p, $v = Any, |c) { %do{"$way {pattern($p)}"}($p, $v, |c)[1] }

law 'assigning to a path creates exactly that path', @paths, -> $p { ('made' => alike(made('=', $p, 42), built($p, 42)), 'gave' => equal(gave('=', $p, 42), 42)) };
law 'and the value is then there',                   @paths, -> $p { equal(gave('read', $p, Any, made('=', $p, 42)), 42) };
law 'reading a path creates nothing',                @paths, -> $p { !gave('read', $p).defined && made('read', $p) === Any };
law ':exists and :delete of a missing path create nothing', @paths, -> $p { ('exists' => gave(':exists', $p) === False && made(':exists', $p) === Any, 'delete' => !gave(':delete', $p).defined && made(':delete', $p) === Any) };
law 'a path assigned twice holds the second value',  @paths, -> $p { alike(made('=', $p, 2, made('=', $p, 1)), built($p, 2)) };

# Many paths of one pattern ('ihi' = array of hashes of arrays). The leaves are exactly what was assigned.
sub leaves($s, @at = ()) {
    given $s {
        when Positional  { |(^.elems).map(-> $i { |leaves(.[$i], (|@at, $i)) }) }
        when Associative { |.keys.sort.map(-> $k { |leaves(.{$k}, (|@at, $k)) }) }
        when *.defined   { (@at.join('/') => $s,).Slip }
        default          { Empty }
    }
}
my @many = (^120).map({ my @kinds = (^(1 + rnd(3))).map({ rnd(2) }); my $n = rnd(9); (^$n).map({ @kinds.map({ step($_) }).eager.List.item }).eager.List.item }).List;
law 'after many assignments the leaves are the paths assigned, with their last values', @many, -> $paths { my $s; my %model; my $n = 0;
    for $paths.list -> $p { $s = made('=', $p, ++$n, $s); %model{$p.join('/')} = $n }
    alike((leaves($s)).sort(*.key).map({ .key => .value }).List, %model.sort(*.key).map({ .key => .value }).List) };
law 'the order of assignments to different paths does not matter', @many, -> $paths { my @u = $paths.unique(:as(*.join('/'))); my $x; my $y;
    $x = made('=', $_, .join('/'), $x) for @u; $y = made('=', $_, .join('/'), $y) for @u.reverse; alike(leaves($x).List, leaves($y).List) };

# The kinds of variable.
law 'the subscript decides: [ ] makes an Array, { } a Hash', (0 .. 20).list, -> $i { my $a; my $h; $a[$i] = 1; $h{$i} = 1;
    ('array' => $a.WHAT === Array && equal($a.elems, $i + 1), 'hash' => $h.WHAT === Hash && equal($h.elems, 1) && $h.keys[0] === ~$i) };
law 'an array or hash variable takes the rest of the path', triples-of((0 .. 4).list, <a b c>, (0 .. 4).list, :n(80)), -> $i, $k, $j { my @a; my %h; @a[$i]{$k}[$j] = 5; %h{$k}[$i][$j] = 5;
    ('array' => alike(@a, built(($i, $k, $j), 5)), 'hash' => alike(%h, built(($k, $i, $j), 5))) };
law 'the many-index form builds what the nested form does', triples-of((0 .. 4).list, (0 .. 4).list, <a b c>, :n(80)), -> $i, $j, $k {
    my @a; my @b; @a[$i; $j] = 1; @b[$i][$j] = 1; my %h; my %g; %h{$k; $i; 'z'} = 1; %g{$k}{$i}<z> = 1; alike(@a, @b) && alike(%h, %g) };

# Other ways of writing to a missing element.
law 'push and its relatives create an array at the end of a path', pairs-of(@paths, int-lists(:n(30)), :n(150)), -> $p, $l { my @want = $l.list;
    ('push', 'append', 'unshift', 'prepend').map({ $_ => alike(made($_, $p, $l), built($p, @want)) }).List };
law 'the sub forms of push and unshift do as well', pairs-of(@paths, int-lists(:n(30)), :n(80)), -> $p, $l { my @want = $l.list; ('sub push', 'sub unshift').map({ $_ => alike(made($_, $p, $l), built($p, @want)) }).List };
law '++ and -- start from 0', @paths, -> $p {
    (('x++' => 1, '++x' => 1, 'x--' => -1, '--x' => -1).map({ .key => alike(made(.key, $p), built($p, .value)) }).Slip, 'x++ gives' => same(gave('x++', $p), 0), '++x gives' => same(gave('++x', $p), 1), '--x gives' => same(gave('--x', $p), -1)).List };
law 'op= starts from the identity of its operator', pairs-of(@paths, (2 .. 9).list, :n(150)), -> $p, $v {
    ('+=' => $v, '*=' => $v, '~=' => ~$v, '//=' => $v, '||=' => $v, 'max=' => $v, '-=' => -$v).map({ .key => alike(made(.key, $p, $v), built($p, .value)) }).List };
law '&&= on a missing element leaves its value undefined', @paths, -> $p { !gave('&&=', $p, 5).defined };
law '++ on an element that is there counts from it', pairs-of(@paths, (-5 .. 5).list, :n(120)), -> $p, $v { my $s = made('=', $p, $v); my $old = gave('x++', $p, Any, $s); equal($old, $v) && alike(made('x++', $p, Any, made('=', $p, $v)), built($p, $v + 1)) };

# The idioms that stand on this.
law 'counting with ++ is a Bag',           int-lists(:n(80)), -> $l { my %n; %n{$_}++ for $l.list; my @n; @n[$_ + 5]++ for $l.list; alike(%n.Map, $l.map(~*).Bag.Map) && equal(@n.grep(*.defined).sum, $l.elems) };
law 'grouping with push is classify',      int-lists(:n(80)), -> $l { my %g; %g{$_ %% 2 ?? 'even' !! 'odd'}.push($_) for $l.list; alike(%g.Map, $l.classify({ $_ %% 2 ?? 'even' !! 'odd' }).Map) };
law 'summing with += is a sum',            int-lists(:n(80)), -> $l { my %s; %s<a><total> += $_ for $l.list; equal(%s<a><total> // 0, $l.sum) && equal(%s.elems, $l ?? 1 !! 0) };

# A missing element can be handed to a raw or rw parameter, and an assignment there still creates it, from any depth.
sub reach(\c, @path) is raw {
    return-rw c unless @path;
    my $k = @path[0]; my @rest = @path[1 .. *];
    $k ~~ Int ?? reach(c[$k], @rest) !! reach(c{$k}, @rest)
}
law 'a missing element handed to an rw parameter is created when assigned to', triples-of((0 .. 4).list, <a b c>, (1 .. 9).list, :n(60)), -> $i, $k, $v { my sub w($c is rw) { $c = $v }; my ($one, $two); my %h; w($one[$i]); w($two[$i]{$k}); w(%h{$k}[$i]);
    ('one step' => alike($one, built(($i,), $v)), 'two steps' => alike($two, built(($i, $k), $v)), 'in a hash' => alike(%h, built(($k, $i), $v))) };
law 'a path walked by a recursive routine, one raw parameter for each step', @long, -> $p { my $s; my $v = reach($s, $p); my $nothing = !$s.defined && !$v.defined; reach($s, $p) = 42; ('reading' => $nothing, 'assigning' => alike($s, built($p, 42))) };

law 'push and unshift make an array of an undefined scalar and of a missing element', int-lists(:n(40)).grep(*.elems).List, -> $l { my ($s, $t, $u, $v); my (@a, @b); my (%h, %g); push $s, |$l; unshift $t, |$l; $u.push(|$l); $v.unshift(|$l); push @a[2], |$l; unshift @b[0], |$l; push %h<k>, |$l; unshift %g<k>, |$l; my @want = $l.list;
    ('push $s' => $s.WHAT === Array && alike($s, @want), 'unshift $s' => $t.WHAT === Array && alike($t, @want), '.push' => alike($u, @want), '.unshift' => alike($v, @want), '@a[2]' => @a[2].WHAT === Array && alike(@a[2], @want) && equal(@a.elems, 3), '@b[0]' => alike(@b[0], @want), '%h<k>' => %h<k>.WHAT === Array && alike(%h<k>, @want), '%g<k>' => alike(%g<k>, @want)) };

# ---- the programs of Roast, with the variable as it is afterwards ----

sub got($program) { my Mu $r; my $e = exception-of({ $r = EVAL $program }); $e.defined ?? "died: $e.^name()" !! $r }
law '++ on a variable, on an element and on what an array constructor holds', (
    ('my $foo = 0; $foo++; $foo', 1), ('my $foo = [0]; $foo[0]++; $foo[0]', 1), ('my $foo = [[0],]; $foo[0][0]++; $foo[0][0]', 1), ('my @foo = $[0]; @foo[0][0]++; @foo[0][0]', 1), ('my $a; $a := ++[$[0]][0][0]; $a', 1),
    ('my $foo = { a => [0] }; $foo<a>[0]++; $foo<a>[0]', 1), ('my %foo = (a => [0]); %foo<a>[0]++; %foo<a>[0]', 1)), -> $program, $want { same(got($program), $want) };
law 'reading what is not there gives nothing and makes nothing, however deep', ('$v<key>', '$v<key2><a><b><c><d><e>', '$v<key2><a><b><c><d><e><f>', '$v[42]', '$v[1][2][3][4][5]', '$v[1][2][3][4][5][6]', '$v<a>[3]<b>'), -> $read {
    my ($value, $variable) = |got("my \$v; my \$e = $read; (\$e, \$v)");
    ('the value' => $value === Any, 'the variable' => $variable === Any, 'in a hash' => equal(got('my %h; ' ~ $read.subst('$v', '%h<z>') ~ '; %h.elems'), 0), 'in an array' => equal(got('my @a; my $e = ' ~ $read.subst('$v', '@a[3]') ~ '; @a.elems'), 0)) };
law 'a hash after its key was mentioned does not have it', [1], -> $ { my %h; my $seen = %h<a>; (%h<a>:!exists) === True && equal(%h.elems, 0) && !$seen.defined };
law 'after an assignment to a missing element: the kind of the variable, and the value', (('$v<key> = 23', '$v<key>', Hash, 23), ('$v[42] = 23', '$v[42]', Array, 23), ('$v<key>[42] = 17', '$v<key>[42]', Hash, 17), ('$v<key><innerkey> = 17', '$v<key><innerkey>', Hash, 17), ('$v[42][23] = 17', '$v[42][23]', Array, 17), ('$v[42]<key> = 17', '$v[42]<key>', Array, 17)), -> $write, $read, $kind, $want {
    my ($undefined, $now, $value, $elems) = |got("my \$v; my \$u = \$v === Any; $write; (\$u, \$v, $read, \$v.elems)");
    ('undefined before' => $undefined === True, 'kind' => $now.WHAT === $kind, 'value' => same($value, $want), 'elems' => equal($elems, $kind === Array ?? 43 !! 1)) };
law 'push and unshift to nothing: the text of what is made', (
    ('my $a; push $a, 1,2,3; ~$a', '1 2 3'), ('my $a; unshift $a, 1,2,3; ~$a', '1 2 3'), ('my @a; push @a[2], 1,2,3; ~@a', '  1 2 3'), ('my %h; push %h<key>, 1,2,3; ~%h', "key\t1 2 3")), -> $program, $want { quietly same-str(~got($program), $want) };
law 'binding to an element that is not there lives and gives nothing yet', ('$v<key>', '$v<key2><a><b><c><d><e><f>', '$v[42]', '$v[1][2][3][4][5][6]'), -> $path { got("my \$v; my \$e := $path; \$e === Any") === True };
law 'and makes everything before it: Roast asks for this, and marks it todo for Rakudo', (('$v<key>', '$v', Hash), ('$v<key2><a><b><c><d><e><f>', '$v<key2><a><b><c><d><e>', Hash), ('$v[42]', '$v', Array), ('$v[1][2][3][4][5][6]', '$v[1][2][3][4][5]', Array)), -> $path, $before, $kind { got("my \$v; my \$e := $path; $before ~~ $kind.^name()") === True };
law 'a sub of a package that is not there may be named but not called', [1], -> $ { ('named' => got('&New::Package::foo; 5') === 5, 'called' => throws-a({ EVAL '&New::Package::foo()' })) };

law 'the same with a semicolon in an array and in a hash', [1], -> $ { my @array; my %hash; @array[42;23] = 17; %hash{'key';'innerkey'} = 17;
    ('array' => same(@array[42][23], 17) && equal(@array.elems, 43) && equal(@array[42].elems, 24), 'hash' => same(%hash<key><innerkey>, 17) && alike(%hash, { key => { innerkey => 17 } })) };

done-laws;
