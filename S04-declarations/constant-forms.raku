# Laws behind roast/S04-declarations/constant-6.d.t and constant.t:
# every way to write a constant (declarator, type, sigil) with every kind of value, and what cannot be done to one.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my role Crate::Of[::T] { }
my class Cat::Food { }

# The spelling of a declaration and of its use: no sigil, a backslash, a $.
my @spellings = (('', '', ''), ('\\', '', ''), ('$', '$', '$')).map(*.List.item).List;
my @declarators = '', 'my', 'our';
my @forms = (@declarators X (0 .. 2) X ('', 'typed')).grep({ .[0] || !.[2] }).map(*.List.item).List;   # a type needs my or our
my @numbered-forms = @forms.map({ (|$_, rnd(1000)).List.item }).List;
my @numbered = (|@declarators, |@declarators).map({ ($_, rnd(1000)).List.item }).List;
my $id = 0;

law 'a constant holds a number, a list, the value of a statement and an object, by each declarator, spelling and type', @numbered-forms, -> $f {
    my ($decl, $s, $typed, $a) = $f.list; my ($d, $u, $n) = @spellings[$s].list; my $i = ++$id;
    my sub t($type) { $typed ?? $type !! '' }
    my $got = EVAL qq:to/END/;
        $decl {t 'Int'} constant {$d}OneK$i = $a;
        $decl {t 'List'} constant {$d}ListK$i = $a, 2, 3;
        my \@loop = do for {$u}ListK$i \{ \$_ \};
        my \$inner;
        \{ $decl {t 'Hash'} constant {$d}StatementK$i = do \{ %(:foo, :bar($a)) \}; \$inner = {$u}StatementK$i \};
        $decl {t 'IO::Path'} constant {$d}PathK$i = 'some'.IO;
        $decl {t 'Crate::Of[Cat::Food]'} constant {$d}CrateK$i = Crate::Of[Cat::Food].new;
        ({$u}OneK$i, {$u}ListK$i, \@loop, \$inner, ?::('{$n}StatementK$i'), {$u}PathK$i, {$u}CrateK$i)
        END
    ('number' => same($got[0], $a), 'list' => alike($got[1], ($a, 2, 3)), 'looped over' => alike($got[2], [$a, 2, 3]), 'statement' => alike($got[3], %(:foo, :bar($a))),
     'seen after its block unless my' => $got[4] === ($decl ne 'my'), 'path' => alike($got[5], 'some'.IO), 'a parametrized role' => $got[6] ~~ Crate::Of[Cat::Food]) };
law 'a typed constant given a value of another type is an X::TypeCheck', (<my our> X (0 .. 2) X ('IO::Path', 'Crate::Of[Cat::Food]', 'Str')).map(*.List.item).List, -> $f {
    my ($decl, $s, $type) = $f.list; throws-a({ EVAL "$decl $type constant {@spellings[$s][0]}WrongK{++$id} = 42" }, X::TypeCheck) };

law 'a constant with @ is one item as a list, the list itself, the Array itself, or the list of a Seq', @numbered, -> $t { my ($decl, $a) = $t.list; my $i = ++$id;
    my $got = EVAL qq:to/END/;
        $decl constant \@OneK$i = $a; $decl constant \@BareK$i = $a, 2, 3; $decl constant \@ParenK$i = ($a, 2, 3); $decl constant \@ArrayK$i = [$a, 2, 3]; $decl constant \@SeqK$i = ($a, 2, 3).Seq;
        my \$hash; \{ $decl constant \@HashK$i = do \{ %(:foo, :bar) \}; \$hash := \@HashK$i \};
        my \@loop = do for \@ParenK$i \{ \$_ \};
        (\@OneK$i, \@BareK$i, \@ParenK$i, \@ArrayK$i, \@SeqK$i, \$hash, \@loop, ?::('\@HashK$i'))
        END
    ('item' => alike($got[0], ($a,)), 'bare' => alike($got[1], ($a, 2, 3)), 'in parens' => alike($got[2], ($a, 2, 3)), 'Array' => alike($got[3], [$a, 2, 3]), 'Seq' => alike($got[4], ($a, 2, 3)),
     'hash' => $got[5] ~~ List && alike($got[5].sort.List, (:bar, :foo)), 'looped over' => alike($got[6], [$a, 2, 3]), 'seen after its block unless my' => $got[7] === ($decl ne 'my')) };
law 'a constant with @ asks what is not Positional for its .cache, which must be Positional', @declarators, -> $decl { my $i = ++$id;
    my $got = EVAL "my \$asked; my class A \{ method cache \{ \$asked++; 42, \} \}; $decl constant \@CacheK$i = A.new; my class B does Positional \{ method cache \{ \$asked += 100 \} \}; $decl constant \@PosK$i = B.new; (\@CacheK$i, \$asked, \@PosK$i ~~ B)";
    ('what .cache gave' => alike($got[0], (42,)), 'asked once' => equal($got[1], 1), 'a Positional as it is' => $got[2],
     'not Positional' => throws-a({ EVAL "my class C \{ method cache \{ 42 \} \}; $decl constant \@BadK$i = C.new" }, X::TypeCheck)) };
law 'a constant with % is a Map of the pairs or of the items two by two; what is Associative stays as it is', @numbered, -> $t { my ($decl, $a) = $t.list; my $i = ++$id;
    my $got = EVAL qq:to/END/;
        $decl constant %FlatK$i = 1, $a, 3, 4; $decl constant %BareK$i = :foo($a), :70bar; $decl constant %ParenK$i = (:foo($a), :70bar); $decl constant %MapK$i = Map.new: (:foo($a), :70bar);
        $decl constant %HashK$i = \{:foo($a), :70bar\}; $decl constant %ObjectK$i = :\{:foo($a), :70bar\}; $decl constant %PairK$i = :foo($a); $decl constant %BagK$i = bag(<a a a b c>);
        my \$inner; \{ $decl constant %DoK$i = do \{ %(:foo, :bar) \}; \$inner = %DoK$i \}
        my \@loop = do for %MapK$i \{ \$_ ~~ Pair \};
        (%FlatK$i, %BareK$i, %ParenK$i, %MapK$i, %HashK$i, %ObjectK$i, %PairK$i, %BagK$i, \$inner, \@loop, ?::('%DoK$i'))
        END
    my $map = Map.new((:foo($a), :70bar));
    ('items' => alike($got[0], Map.new((1 => $a, 3 => 4))), 'pairs' => alike($got[1], $map), 'in parens' => alike($got[2], $map), 'Map' => alike($got[3], $map), 'Hash' => alike($got[4], %(:foo($a), :70bar)),
     'object hash' => alike($got[5], :{:foo($a), :70bar}), 'Pair' => alike($got[6], :foo($a).Pair), 'Bag' => alike($got[7], <a a a b c>.Bag), 'statement' => alike($got[8], %(:foo, :bar)),
     'looped over' => alike($got[9], [True, True]), 'seen after its block unless my' => $got[10] === ($decl ne 'my')) };
law 'a constant with % asks what is not Associative for its .Map, which must be Associative', @declarators, -> $decl { my $i = ++$id;
    my $got = EVAL "my \$asked; my class A \{ method Map \{ \$asked++; Map.new: (:42foo, :70bar) \} \}; $decl constant %AskK$i = A.new; my class B does Associative \{ method Map \{ \$asked += 100 \} \}; $decl constant %AssocK$i = B.new; (%AskK$i, \$asked, %AssocK$i ~~ B)";
    ('what .Map gave' => alike($got[0], Map.new((:42foo, :70bar))), 'asked once' => equal($got[1], 1), 'an Associative as it is' => $got[2],
     'not Associative' => throws-a({ EVAL "my class C \{ method Map \{ 42 \} \}; $decl constant %BadK$i = C.new" }, X::TypeCheck)) };
law 'an odd number of items is no constant %', (@declarators X ('42', '1, 2, 3')).map(*.List.item).List, -> $f { throws-a({ EVAL "$f[0] constant \%OddK{++$id} = $f[1]" }, X::Hash::Store::OddNumber) };
law 'a constant with @ or % takes no type', (<my our> X <@ %> X ('Int', 'List', 'IO::Path', 'Crate::Of[Cat::Food]')).map(*.List.item).List, -> $f {
    throws-a({ EVAL "$f[0] $f[2] constant $f[1]TypedK{++$id} = :a(42)" }, X::ParametricConstant) && throws-a({ EVAL "$f[0] $f[2] constant $f[1]TypedK{++$id} = 1, 2" }, X::ParametricConstant) };

# What cannot be done to a constant, even when it would change nothing.
my @changes = '= 5', '= 2 + 3', '= $same', ':= 5', ':= { 23 }', '++', '--', '+= 0', '+= 2', '*= 1', '~= ""', '-= 0', '.++';
law 'a constant cannot be assigned, bound, incremented or changed by an operator, not even to its own value', <K $k>.list, -> $name {
    my $got = EVAL "my constant $name = 5; my \$same = $name; my \@bad; for \@changes -> \$c \{ my \$lived = False; try \{ EVAL q[$name ] ~ \$c; \$lived = True \}; \@bad.push(\$c) if \$lived || $name !=== 5 \}; \@bad";
    alike($got, []) };
law 'the value a sub gives back cannot be incremented when it is a constant', (5, 64522).list, -> $x { my sub con { $x }; throws-a({ ++con() }) && throws-a({ ++con }) && con() == $x };

# A constant is worked out at compile time, from whatever is known by then.
my %Source; BEGIN { %Source = a => 582, b => 7 }
constant @Items = 0, 582, (3, 4); constant %Items = { a => 582, b => [1, 2] };
constant ItemOne = @Items[1]; constant ItemA = %Items<a>; constant ItemB1 = %Items<b>[1];
{ my $early = 42; BEGIN { $early = 23 }; constant FromBegin = $early }
law 'a constant may be an element of another, and sees what BEGIN did before it and not after', (1,), -> $ {
    ('element' => equal(ItemOne, @Items[1]) && equal(ItemOne, 582), 'value' => equal(ItemA, 582), 'deeper' => equal(ItemB1, 2), 'BEGIN' => equal(FromBegin, 23)) };
{ { constant InnerSeen = 42 } }
law 'a constant of an inner block is our: its name is known after the block', (1,), -> $ { equal(InnerSeen, 42) && equal(EVAL('InnerSeen'), 42) && equal(EVAL('OUR::InnerSeen'), 42) };
constant Outside = 6;
class Holds { constant Within = 5; constant \escaped = 3; has $.x = Within; has $.y = Holds::Within; has $.z = Outside }
law 'in a class, attributes may start as a constant of the class, short or with its name, or one around it', (1,), -> $ { my $h = Holds.new;
    ('short' => equal($h.x, 5), 'with the class' => equal($h.y, 5), 'outer' => equal($h.z, 6), 'from outside' => equal(Holds::Within, 5), 'with a backslash' => equal(Holds::escaped, 3)) };
enum Colour::Of <red green blue>; my constant Alias = Colour::Of; my constant Green = Colour::Of::green;
law 'a constant that is an enum or one of its values is that very thing', (1,), -> $ { ('enum' => Alias === Colour::Of, 'value through it' => Alias::red === Colour::Of::red && Alias::blue == Colour::Of::blue, 'value' => Green === Colour::Of::green && Green == 1, 'coercion' => Alias(2) === Colour::Of::blue) };
constant Fib := 0, 1, *+* ... *; constant Endless = 0 .. *; constant @Kept = (^40).grep(* %% 3); constant @Evens = (0, 2 ... *);
law 'a constant that is an endless or lazy list can be indexed, again and again', (flat 0 .. 30, 100, 100_000).List, -> $n { my ($a, $b) = 0, 1; ($a, $b) = $b, $a + $b for ^min($n, 100);
    ('sequence' => equal(Fib[min($n, 100)], $a), 'range' => equal(Endless[$n], $n), 'Seq kept' => alike(@Kept[$n], ($n * 3 < 40 ?? $n * 3 !! Nil)), 'Seq read twice' => alike([@Kept>>.Str], [(^40).grep(* %% 3)>>.Str]) && alike([@Kept>>.Str], [@Kept>>.Str]),
     'Positional' => @Kept ~~ Positional, '@ endless' => equal(@Evens[min($n, 100)], 2 * min($n, 100))) };
constant Yes = 'foo' ~~ 'foo'; constant No = 'foo' ~~ 'bar'; constant Missed = 'foo' ~~ /bar/; constant Found = 'foo' ~~ /o+/;
constant %Escapes = (^128).map({; chr($_) => sprintf '%%%02X', $_ }).hash; constant $Separator = rx/(<[\\/]>)/;
law 'a constant takes the result of a match, a truth value, a regex', ('c:\\g\\b.mp4', 'a/b', 'plain').list, -> $s { my $i = $s.comb.first(* eq '\\' | '/', :k);
    ('True' => Yes === True, 'False' => No === False, 'missed' => !Missed, 'found' => same-str(~Found, 'oo'), 'regex' => ($s ~~ $Separator) ?? $/.from == $i && ~$0 eq $s.comb[$i] !! !$i.defined) };
law 'a constant hash made by map', (^128).list, -> $c { same-str(%Escapes{chr $c}, '%' ~ ($c < 16 ?? '0' !! '') ~ $c.base(16)) };
law 'neither a constant nor a variable with @ flattens the lists it is given', (1 .. 4).list, -> $n { my $inner = '<' ~ (<b c d e f>.head($n + 1).join(' ')) ~ '>'; my $want = <b c d e f>.head($n + 1).List;
    my $got = EVAL "((my \@ = 'a', $inner), (constant \@ = 'a', $inner))"; ('my' => alike($got[0][1], $want), 'constant' => alike($got[1][1], $want), 'two items' => $got[0].elems == 2 && $got[1].elems == 2) };
law 'a constant made by .= new is an object of its type', (1, 'some text').list, -> $v { my $got = EVAL "my class Holder \{ has \$.val \}; my Holder constant Ticket .= new(:val({$v.raku})); (Ticket ~~ Holder, Ticket.val)"; $got[0] && same($got[1], $v) };

# A constant with & is another name for an operator.
constant &infix:<`> = &infix:<+>; constant &infix:<×+> = &infix:<*>; constant &postfix:<`> = &prefix:<?>;
multi sub infix:<☃>(Int $a, Int $b) { $a * $b }
constant &infix:<☄> := &infix:<☃>;
multi sub infix:<☄>(Str $a, Int $b) { $a x $b }
law 'a constant & is another name for an operator, with its precedence, also in another category', ((1, 5, 3), (1, 2, 3), |triples-of((1 .. 9).list, (0 .. 9).list, (0 .. 9).list, :n(40))).List, -> $a, $b, $c {
    ('synonym' => equal(($a ` $b), $a + $b), 'precedence' => equal(($a ` $b * $c), $a + $b * $c), 'precedence of two' => equal(($a ` $b ×+ $c), $a + $b * $c), 'prefix made postfix' => ($b)` === ?$b) };
law 'a multi operator and its other name have the same candidates, also those added later', pairs-of((0 .. 9).list, (0 .. 9).list, :n(100)), -> $a, $b {
    ('own name' => equal(($a ☃ $b), $a * $b), 'other name' => equal(($a ☄ $b), $a * $b), 'added by the other name' => same-str(('A' ☄ $b), 'A' x $b) && same-str(('B' ☃ $b), 'B' x $b)) };

# The comment at the head of constant-6.d.t: no container may be left in a constant.
law 'a constant made from a variable keeps its value when the variable changes', (1, 'text').list, -> $v { my $got = EVAL "my \$v; BEGIN \{ \$v = {$v.raku} \}; my constant K = \$v; my \$was = K; \$v = 0; (\$was, K)"; same($got[0], $v) && same($got[1], $v) };

done-laws;
