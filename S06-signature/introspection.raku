# Laws behind roast/S06-signature/introspection.t and multi-invocant.t
# Not covered: multiple-signatures.t (several signatures for one multi with | are not implemented; Roast skips the file)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Parameters written out, with what each is: name, sigil, and the flags that are set.
my @params = (
    ('$a', <positional>), ('Int $a', <positional>), ('@a', <positional>), ('%a', <positional>), ('&a', <positional>), ('$a?', <positional optional>),
    ('$a = 2', <positional optional>), (':$a', <named optional>), (':$a!', <named>), (':$a = 2', <named optional>), (':x($a)', <named optional>),
    ('$a is rw', <positional rw>), ('$a is copy', <positional copy>), ('$a is raw', <positional raw>), ('*@a', <slurpy>), ('**@a', <slurpy>), ('+@a', <slurpy>),
    ('*%a', <named slurpy>), ('|a', <capture raw>), ('\a', <positional raw>)).map({ (.[0], .[1].List).item }).eager.List;
law 'the flags of a parameter are those it was written with', @params, -> ($text, @flags) {
    my $p = EVAL(":($text)").params[0];
    <optional named rw copy raw capture slurpy>.map(-> $m { $m => (?$p."$m"() === ?($m (elem) @flags)) }).eager.List };
law 'the sigil, the name and the type of a parameter', (<$ @ % &> X <a b-c x1> X ('', 'Int')).map(*.List).eager.List, -> $sigil, $name, $type {
    my $p = EVAL('sub (' ~ ($sigil eq '&' ?? '' !! $type) ~ ' ' ~ $sigil ~ $name ~ ') { }').signature.params[0];
    ('name' => same-str($p.name, $sigil ~ $name), 'sigil' => same-str($p.sigil, $sigil),
     'type' => ($sigil eq '$' ?? $p.type === ($type ?? Int !! Any) !! $p.type ~~ (%('@' => Positional, '%' => Associative, '&' => Callable){$sigil}))) };
law 'prefix and suffix of a parameter', (('$a', '', ''), ('$a?', '', '?'), (':$a', '', ''), (':$a!', '', '!'), ('*@a', '*', ''), ('**@a', '**', ''), ('+@a', '+', ''), ('*%a', '*', ''), ('@a = [1]', '', '')), -> $text, $prefix, $suffix {
    my $p = EVAL(":($text)").params[0];
    same-str($p.prefix, $prefix) && same-str($p.suffix, $suffix) };

# Signatures made of several of them: .raku is Raku code for the same signature.
my @alone  = '$a', 'Int $b', '@c', 'Str %d', '&e', 'Int:D $f', '$', '\g', 'Int() $k', '$m is rw', '$n is copy', '@p is raw';
my @then   = '$q?', '$r = 2', 'Int $s?';
my @names  = ':$t', ':$u!', ':x(:$v)', 'Int :$w = 3', ':y($z)';
my @texts  = (^70).map({ (|(^rnd(4)).map({ one-of(@alone) }).unique.eager, |(rnd(2) ?? one-of(@then) !! Empty), |(rnd(3) ?? Empty !! one-of(('*@aa', '**@aa', '+@aa'))),
    |(^rnd(3)).map({ one-of(@names) }).unique.eager, |(rnd(3) ?? Empty !! '*%bb')).join(', ') }).eager.List;
law 'a signature written by .raku and read back is the same signature', @texts, -> $text {
    my $s = EVAL ":($text)";
    my $back = EVAL $s.raku.subst('= { ... }', { '= ' ~ ($/.prematch.ends-with('$w ') ?? 3 !! 2) }, :g);
    ('.raku again' => same-str($back.raku, $s.raku), 'arity' => equal($back.arity, $s.arity), 'count' => $back.count == $s.count,
     'names' => same-str($back.params.map({ .name // '' }).join(' '), $s.params.map({ .name // '' }).join(' '))) };
law 'a signature is eqv to itself written again, and .gist is .raku without the colon', @texts.grep({ !.contains('=') }).list, -> $text {
    my ($s, $t) = EVAL(":($text)"), EVAL(":($text)");
    ('eqv' => $s eqv $t, 'gist' => same-str(':' ~ $s.gist, $s.raku)) };
law 'signatures of other parameters are not eqv', pairs-of(@alone.grep(* ne '$'), @alone.grep(* ne '$'), :n(40)), -> $a, $b {
    (EVAL(":($a)") eqv EVAL(":($b)")) === ($a eq $b) };

law 'the default of a parameter is code that gives the value', (-5 .. 5).list, -> $n {
    my @p = EVAL(":(\$x = $n, \$y = \{ $n * 2 \}, \$z?)").params;
    ('code' => @p[0].default ~~ Code, 'value' => equal(@p[0].default.(), $n), 'a block as the default' => equal(@p[1].default.().(), 2 * $n), 'none' => !@p[2].default.defined) };
law 'the constraints of a parameter are what it checks', (-10 .. 10).list, -> $n {
    my sub f(Int $x where * %% 3) { }
    my sub g(Any $x where Int) { }
    ('where' => ?($n ~~ &f.signature.params[0].constraints) === $n %% 3, 'type' => ?($n ~~ &g.signature.params[0].constraints) && ?($n + 0.5 !~~ &g.signature.params[0].constraints),
     'none' => ?($n ~~ (-> $x { }).signature.params[0].constraints), 'literal' => EVAL(":($n)").params[0].constraints == $n) };
law 'named_names are all the names an argument may be given by', (1 .. 4).list, -> $k {
    my @n = <p q r s>.head($k);
    my $inner = '$v';
    $inner = ":{$_}($inner)" for @n.reverse;
    my $p = EVAL(":($inner)").params[0];
    same-str($p.named_names.sort.join(' '), @n.join(' ')) && same-str($p.name, '$v') };
law 'type_captures names the captured type', <T U Some-Type>, -> $t {
    my $p = EVAL(":(::$t \$x)").params[0];
    my $q = EVAL("sub (::$t \$x, $t \$y) \{ }").signature.params[0];
    same-str($p.type_captures.join(' '), $t) && same-str($q.type_captures.join(' '), $t) };
law 'what stands after ;; takes no part in multi dispatch', (^5).list, -> $k {
    my @all = <$a $b $c $d>;
    my $s = EVAL ':(' ~ @all.head($k).join(', ') ~ ';; ' ~ @all.skip($k).join(', ') ~ ')';
    ('multi-invocant' => alike($s.params.map({ ?.multi-invocant }).List, (^4).map(* < $k).List),
     '.raku' => $k == 4 || same-str($s.raku, ':(' ~ @all.head($k).join(', ') ~ ';; ' ~ @all.skip($k).join(', ') ~ ')')) };
law 'without ;; every parameter takes part', ('$a', '$a, $b', '$a, :$b', '*@a, *%b'), -> $text {
    ?EVAL(":($text)").params.map(*.multi-invocant).all };

done-laws;
