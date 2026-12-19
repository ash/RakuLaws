# Laws behind roast/S11-compunit/compunit-dependencyspecification.t and compunit-repository.t
# Not covered: rt126904.t, which loads files
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @names    = (^40).map({ (^(1 + rnd(3))).map({ one-of(<Foo Bar Baz Test JSON>) ~ (rnd(2) ?? '' !! rnd(9)) }).join('::') }).List;
my @versions = (^60).map({ (^(1 + rnd(3))).map({ rnd(12) }).join('.') }).List;
sub spec($name, *%m) { CompUnit::DependencySpecification.new(:short-name($name), |%m) }

law 'a specification needs a short name, which is a string', (1, 2.5, True, Any, Nil), -> $x { throws-a({ CompUnit::DependencySpecification.new }) && throws-a({ CompUnit::DependencySpecification.new(:short-name($x // Int)) }) };
law 'what is not asked for matches anything: the matchers are True', @names, -> $n { my $s = spec($n); ('name' => same-str($s.short-name, $n), 'version' => $s.version-matcher === True, 'auth' => $s.auth-matcher === True, 'api' => $s.api-matcher === True) };
law 'what is asked for is kept', pairs-of(@names, @versions), -> $n, $v { my $s = spec($n, :version-matcher($v), :auth-matcher('zef:me'), :api-matcher('1')); $s.version-matcher eq $v && $s.auth-matcher eq 'zef:me' && $s.api-matcher eq '1' };
law 'it is written as in a use statement', pairs-of(@names, @versions), -> $n, $v { ('name' => same-str(~spec($n), $n), 'ver' => same-str(~spec($n, :version-matcher($v)), "{$n}:ver<$v>"), 'all' => same-str(~spec($n, :version-matcher($v), :auth-matcher('me'), :api-matcher('2')), "{$n}:ver<$v>:auth<me>:api<2>")) };

# How a version is matched by what was asked for.
law 'a version matches itself, its own + and *', @versions, -> $v { my $x = Version.new($v); ('itself' => ?($x ~~ Version.new($v)), '+' => ?($x ~~ Version.new("$v+")), '*' => ?($x ~~ Version.new('*')), '.*' => ?($x ~~ Version.new("$v.*"))) };
law 'v+ matches what is not before v', pairs-of(@versions, @versions), -> $a, $b { my ($x, $y) = Version.new($a), Version.new($b); ?($x ~~ Version.new("$b+")) === (($x cmp $y) != Less) };
law 'v.* matches the versions that begin with v', pairs-of(@versions, @versions), -> $a, $b { my @x = $a.split('.'); my @y = $b.split('.'); @x.push('0') while @x < @y; ?(Version.new($a) ~~ Version.new("$b.*")) === (@x.head(+@y).List eqv @y.List) };

# The role every repository does.
my @needed = <id need loaded>;
law 'a class that does CompUnit::Repository must have id, need and loaded', @needed.combinations.map(*.List.item).List, -> $c { my $src = 'my class :: does CompUnit::Repository { ' ~ $c.map({ "method {$_}() \{ \}" }).join('; ') ~ '; method load() { } }';
    my $e = exception-of { EVAL $src; 1 }; $c.elems == 3 ?? !$e.defined !! $e.defined };
law 'every repository in the chain does the role', [1], -> $ { $*REPO ~~ CompUnit::Repository && so($*REPO.repo-chain.map({ $_ ~~ CompUnit::Repository }).all) };

done-laws;
