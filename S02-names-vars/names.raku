# Laws behind roast/S02-names-vars/names.t, varnames.t and variables-and-packages.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

my @ints  = ints(:n(60));
my @names = words-domain(:n(80)).grep({ .chars > 2 && $_ ne 'word' }).map({ 'n' ~ $_ }).unique.list;
my @nv    = pairs-of(@names, @ints, :n(60));
my @two   = pairs-of(@ints, @ints, :n(150));

package Terrain { our $height = 0; package Hill { our $mountain = 1024 } }

# ---- every way to name a variable reaches the same variable ----
law 'a lexical: $x, ::<$x>, MY::<$x>, $MY::x, ::("\$x") and $::("x")', @nv, -> $n, $v {
    my $src = "my \$$n = $v; ";
    ('::<>' => EVAL($src ~ "::<\$$n>") === $v, 'MY::<>' => EVAL($src ~ "MY::<\$$n>") === $v, '$MY::' => EVAL($src ~ "\$MY::$n") === $v,
     '::()' => EVAL($src ~ "::('\$$n')") === $v, '$::()' => EVAL($src ~ "\$::('$n')") === $v, '::{}' => EVAL($src ~ "::\{'\$$n'\}") === $v,
     'same container' => EVAL($src ~ "::<\$$n> =:= \$$n") === True) };
law 'assigning through any of the names changes the variable', @nv, -> $n, $v {
    EVAL("my \$$n = 0; ::<\$$n> = $v; \$$n") === $v && EVAL("my \$$n = 0; \$::('$n') = $v; \$$n") === $v && EVAL("my \$$n = 0; MY::<\$$n> = $v; \$$n") === $v };
law 'a package variable: $A::B::x, A::B::<$x>, $::("A")::B::x and ::("A::B")', @ints, -> $v {
    $Terrain::Hill::mountain = $v; my $pkg = 'Terrain';
    ('::<>' => Terrain::Hill::<$mountain> === $v, '$::()::' => $::($pkg)::Hill::mountain === $v, '::("A::B")' => ::('Terrain::Hill').WHO<$mountain> === $v,
     '$::("A::B::x")' => $::('Terrain::Hill::mountain') === $v) };
law 'names of any characters live in a stash under ::{}', pairs-of(('!@#$', 'a b', '', '1', 'x::y', 'é', '$', "\n"), @ints, :n(60)), -> $k, $v {
    my $key = '$' ~ $k; Terrain::{$key} = $v; my $got = Terrain::{$key}; Terrain::{$key}:delete; $got === $v && !(Terrain::{$key}:exists) };

# ---- scopes ----
law '$OUTER::x is the x of the enclosing scope',       @two, -> $a, $b { my $x = $a; { my $x = $b; $OUTER::x === $a && $x === $b } };
law '$OUTER::OUTER::x goes two scopes up',             triples-of(@ints, @ints, @ints, :n(150)), -> $a, $b, $c {
    my $x = $a; { my $x = $b; { my $x = $c; $OUTER::OUTER::x === $a && $OUTER::x === $b && $x === $c } } };
law 'an inner declaration hides the outer one only inside its block', @two, -> $a, $b { my $x = $a; my $inner = do { my $x = $b; $x }; $inner === $b && $x === $a };
law 'a closure keeps the variable it was made with',   @two, -> $a, $b { my $x = $a; my &get = { $x }; my &set = { $x = $^v }; { my $x = $b; set($b + 1) }; get() === $b + 1 && $x === $b + 1 };
law 'each call of a sub has its own lexicals',         @ints, -> $v { sub counter() { my $n = $v; $n++; $n }; counter() === $v + 1 && counter() === $v + 1 };
law 'a block may not use a variable before declaring another of that name in it', @ints, -> $v { !(try EVAL("my \$x = $v; \{ my \$y = \$x; my \$x = 1; \$y \}")).defined };

# ---- what is a name ----
law 'a sigil, a twigil and a name make different variables', @ints, -> $v {
    EVAL("my \$a = $v; my \@a = 1, 2; my \%a = k => 3; my \&a = \{ 4 \}; (\$a, +\@a, \%a<k>, a())") eqv ($v, 2, 3, 4) };
law 'a name with adverbs is another name, spelled in any equal way', @nv, -> $n, $v {
    my $src = "my \$$n = 0; my \${$n}:foo<a b>:bar = $v; ";
    ('<>' => EVAL($src ~ "\${$n}:foo<a b>:bar") === $v, '«»' => EVAL($src ~ "\${$n}:foo«a b»:bar") === $v, '[]' => EVAL($src ~ "\${$n}:foo['a','b']:bar") === $v,
     '()' => EVAL($src ~ "\${$n}:foo('a','b'):bar") === $v, 'plain' => EVAL($src ~ "\$$n") === 0, 'other' => !(try EVAL($src ~ "\${$n}:foo<a c>:bar")).defined) };
law 'a Pair key that is a keyword is still a key',     <rule token regex if for my sub class method q m s y tr>, -> $kw { my $p = EVAL("($kw => 1)"); $p ~~ Pair && $p.key eq $kw };
law 'a sub may be called self, and a keyword with a suffix is an ordinary name', <if for while given loop do my sub>, -> $kw {
    EVAL("sub {$kw}-rest \{ 7 \}; {$kw}-rest") == 7 && EVAL("sub {$kw}'rest \{ 8 \}; {$kw}'rest") == 8 && EVAL("my \${$kw} = 9; \${$kw}") == 9 && EVAL('sub self { 4 }; self()') == 4 };
law 'a name may not hold ! or end in a colon pair with ::', @names, -> $n {
    !(try EVAL("my \${$n}!x = 1; 1")).defined && !(try EVAL("my \${$n}:o::b:ar = 1; 1")).defined };
law 'a variable needs a sigil or a backslash',         @nv, -> $n, $v {
    !(try EVAL("my $n = $v; 1")).defined && !(try EVAL("my Int $n; 1")).defined && EVAL("my \\$n = $v; $n") === $v };
law 'the reserved package names cannot be declared',   <MY OUR CORE GLOBAL PROCESS COMPILING DYNAMIC CALLER CALLERS OUTER OUTERS LEXICAL UNIT SETTING CLIENT>, -> $p {
    !(try EVAL("module $p \{ \}; 1")).defined };
law 'calling a sub of a package that has none is an error naming it', @names, -> $n { my $e = (try EVAL("Terrain::{$n}()")) // $!; $e ~~ Exception };

done-laws;
