# Laws behind roast/S04-declarations/smiley.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(9)), ints(:n(30));
my @values = flat @ints, Int, Int, Int;                 # defined Ints and the Int type object
my @mixed  = flat @ints.head(10), Int, 'str', Str, 2.5, Rat, Any, [1], Array;

law 'Int:D takes a defined Int and nothing else', @values, -> $v {
    my Int:D $d = 0;
    my $lived = (try { $d = $v; True }) // False;
    ('lives' => $lived === $v.defined, 'value' => ($v.defined ?? $d === $v !! $d === 0)) };
law 'Int:U takes the type object and nothing else', @values, -> $v {
    my Int:U $u;
    my $lived = (try { $u = $v; True }) // False;
    ('lives' => $lived === !$v.defined, 'value' => $u === Int) };
law 'Int:_ and plain Int take both', @values, -> $v {
    my Int:_ $a;
    my Int   $b;
    my $lived = (try { $a = $v; $b = $v; True }) // False;
    $lived && $a === $v && $b === $v };
law 'a failed assignment is an X::TypeCheck::Assignment that names the variable', @values, -> $v {
    my Int:D $defined-only = 0;
    my Int:U $undefined-only;
    try { $v.defined ?? ($undefined-only = $v) !! ($defined-only = $v) }
    ('type' => $! ~~ X::TypeCheck::Assignment, 'symbol' => same-str($!.symbol, $v.defined ?? '$undefined-only' !! '$defined-only')) };
law 'smartmatch against a smiley type asks for the type and for definedness', @mixed, -> $v {
    ('D' => ($v ~~ Int:D) === ($v ~~ Int && $v.defined), 'U' => ($v ~~ Int:U) === ($v ~~ Int && !$v.defined),
     '_' => ($v ~~ Int:_) === ($v ~~ Int), 'Any:D' => ($v ~~ Any:D) === $v.defined) };
law 'a parameter with a smiley accepts what the smartmatch accepts', @mixed, -> $v {
    my sub d(Int:D $x) { 'ok' }
    my sub u(Int:U $x) { 'ok' }
    my sub a(Int:_ $x) { 'ok' }
    ('D' => (try d($v)).defined === ($v ~~ Int:D), 'U' => (try u($v)).defined === ($v ~~ Int:U),
     '_' => (try a($v)).defined === ($v ~~ Int)) };
law 'multi subs choose by definedness', @values, -> $v {
    my multi sub which(Int:D $x) { 'defined' }
    my multi sub which(Int:U $x) { 'undefined' }
    same-str(which($v), $v.defined ?? 'defined' !! 'undefined') };
law 'a :D variable must be given a value where it is declared', <Int Str Rat Any>, -> $type {
    my $bare = try EVAL "my {$type}:D \$a; 1";
    my $error = $!;
    my $u = EVAL "my {$type}:U \$a; \$a";
    ('needs value' => !$bare.defined && $error ~~ X::Syntax::Variable::MissingInitializer, ':U starts as the type' => $u === ::($type)) };
law 'an unknown smiley is an error', <foo d u X>, -> $smiley {
    my $r = try EVAL "my Int:$smiley \$a; 1";
    !$r.defined && $! ~~ X::InvalidTypeSmiley };
law 'use variables sets the smiley of a declaration that has none', (<:D :U :_> X <Int 42>).map(*.List.item).list, -> $t {
    my ($pragma, $value) = $t.list;
    my $r = try EVAL "use variables $pragma; my Int \$a = $value; 'lived'";
    my $lives = $pragma eq ':_' || ($pragma eq ':D') === ($value eq '42');
    ($r.defined && $r eq 'lived') === $lives };
law 'an explicit smiley is stronger than the pragma', (<:D :U :_> X <:D :U :_> X <Int 42>).map(*.List.item).list, -> $t {
    my ($pragma, $smiley, $value) = $t.list;
    my $r = try EVAL "use variables $pragma; my Int$smiley \$a = $value; 'lived'";
    my $lives = $smiley eq ':_' || ($smiley eq ':D') === ($value eq '42');
    ($r.defined && $r eq 'lived') === $lives };
law 'an array of Int:D holds defined Ints only', @values, -> $v {
    my Int:D @a = 1, 2;
    my $lived = (try { @a[1] = $v; True }) // False;
    ('lives' => $lived === $v.defined, 'kept' => (@a[1] === ($v.defined ?? $v !! 2))) };

# What a smiley means, written down once: which of no value, the type object and 42 it lets a variable start with.
my %starts = ':_' => (True, True, True), ':U' => (True, True, False), ':D' => (False, False, True);
law 'in a block with use variables, a declaration has its own smiley, or else that of the pragma', (('', ':_', ':U', ':D') X ('', ':_', ':U', ':D')).map(*.List.item).list, -> $t {
    my ($pragma, $own) = $t.list; my @can = %starts{$own || $pragma || ':_'}.list; my $use = $pragma ?? "use variables $pragma;" !! '';
    my @inits = @can[0] ?? ('', ' = Int', ' = 42') !! (' = Int', ' = 42');
    my @got = EVAL "my (\@r, \$v, \$e); \{ $use " ~ @inits.map({ "\$v = Nil; \$v = try \{ my Int$own \$a$_; \$a \}; \$e = \$!; \@r.push: (\$e ?? \$e !! \$v);" }).join(' ') ~ ' }; @r';
    my @want = (Int, Int, 42).tail(@inits); my @may = @can.tail(@inits);
    my $alone = @can[0] ?? Nil !! exception-of({ EVAL "$use my Int$own \$a" });
    ('each start' => so((^@inits).map({ @may[$_] ?? @got[$_] === @want[$_] !! @got[$_] ~~ X::TypeCheck::Assignment && @got[$_].symbol eq '$a' }).all),
     'a value is needed' => @can[0] || ($alone ~~ X::Syntax::Variable::MissingInitializer && $alone.type eq 'Int:D' && ($own ne '' || $alone.implicit eq ':D by pragma'))) };
law 'a variable, array or hash of a :D type refuses Nil, as it refuses the type object', (<Int:D Str:D Any:D> X ('$x = V', '@x = V', '%x = foo => V') X <Nil T>).map(*.List.item).list, -> $t { my ($type, $decl, $value) = $t.list;
    throws-a({ EVAL "my $type $decl".subst('V', $value eq 'T' ?? $type.substr(0, *-2) !! 'Nil') }, X::TypeCheck::Assignment) };

done-laws;
