# Laws behind roast/S02-literals/adverbs.t, pairs.t, autoref.t, listquote.t, types.t and pod.t: the colon pair of a variable with
# any sigil and twigil, when a pair is a named argument, what a pair holds whole, and what <...> may follow.
# Not covered: pod.t:11-28, $=pod<DATA>, $=DATA and @=DATA, which Rakudo does not have.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = ints(:n(30));
my @words = words-domain(:n(40)).grep({ $_ ne any(<s m q y tr rx qq qw Q>) }).List;

# ---- :$name ----
# The spelling after the colon, the key, and a program around it.
my @spelled = ('$=pod', 'pod'), ('$?PACKAGE', 'PACKAGE'), ('$?FILE', 'FILE'), ('$*CWD', 'CWD'), ('$*PID', 'PID'), ('$*OUT', 'OUT'), ('@*ARGS', 'ARGS'), ('%*ENV', 'ENV'), ('$~MAIN', 'MAIN'), ('@~MAIN', 'MAIN'), ('%~MAIN', 'MAIN');
law ':$*name, :$?name, :$=name and :$~name, with any sigil, are name => the variable', @spelled, -> $var, $key { my ($p, $v) = |EVAL("(:$var), ($var)"); ('key' => same-str($p.key, $key), 'value' => $p.value === $v || $p.value eqv $v) };
law 'the same for the parameters of a block, positional and named', int-lists(:n(40)), -> $l { my @a = $l.list; my %h = a => $l.elems; my $n = $l.elems;
    ('$^' => alike({ :$^f }($n), (f => $n)), '@^' => alike({ :@^f }(@a), (f => @a)), '%^' => alike({ :%^f }(%h), (f => %h)), '&^' => { :&^f }(&abs).value === &abs,
     '$:' => alike({ :$:f }(:f($n)), (f => $n)), '@:' => alike({ :@:f }(:f(@a)), (f => @a)), '%:' => alike({ :%:f }(:f(%h)), (f => %h)), '@: of a list' => alike({ :@:f }(:f($l.List)), (f => $l.List))) };
law 'the same for the attributes of an object', @ints, -> $v { my class Holder { has $.a; has @.b; has %.c; method pairs-of-all { (:$!a, :@!b, :%!c, :$.a) } }; my @b = $v, 1; my %c = k => $v;
    alike(Holder.new(:a($v), :@b, :%c).pairs-of-all, (a => $v, b => @b, c => %c, a => $v)) };
law ':$<name>, :@<name> and :%<name> are name => the capture', (1 .. 12).list, -> $n { 'a' x ($n + 3) ~~ / $<fee>=a $<fie>=[a+] $<foe>=( $<fum>=(a) ) /;
    ('$<>' => (:$<fee>).key eq 'fee' && (:$<fee>).value === $<fee>, '@<>' => (my $p = :@<fie>).key eq 'fie' && $p.value eqv @<fie>, '%<>' => (my $q = :%<foe>).key eq 'foe' && $q.value eqv %<foe>) };
law 'colon pairs side by side, with white space, commas or nothing between them', (|((42, 'C'),), |pairs-of(@ints, @words.grep({ $_ ne any(<a b c>) }).List, :n(40))).List, -> $v, $w { my sub foo(:$a, :$b, :$c, *%rest) { ($a, $b, $c, %rest.elems) }; my $all = (True, $v, False, 0);
    ('none' => alike(foo(:a:b($v):!c), $all), 'spaces' => alike(foo(:a :b($v) :!c), $all), 'commas' => alike(foo(:a, :b($v), :!c), $all), 'mixed' => alike(foo(:a:b($v), :!c), $all),
     'hash' => alike({:a<A> :b($v), :c($w)}, { a => 'A', b => $v, c => $w }) && alike({:a<A>, :b($v), :c($w)}, {:a<A> :b($v) :c($w)}), 'list' => alike((:a :b($v)), (a => True, b => $v))) };

# ---- a named argument, or a pair ----
sub how(*@p, *%n) { "{ +@p } { @p.map(*.^name).join(',') }|{ %n.keys.sort.join(',') }" }
my @calls = ('how(ARG)', '&how(ARG)', '&how.(ARG)', '$how(ARG)', '$how.(ARG)', '$obj.how(ARG)', '(how ARG)');
my @named = ('a => 42', ':a(42)', ':a', ':!a', ':a[1, 2]', ':a{ b => 1 }', ':$a', ':42a', '|(a => 42)', '|$pair', '|%hash');
my @positional = ('"a" => 42', '(a => 42)', '(:a(42))', '(:a)', '((:a))', '$pair', '$key => 42', '@keys => 42', 'get-pair()', '("a" => 42)', '("a") => 42', '|@pairs', '@pairs[0]', '|(a => 42,)', '%hash.pairs[0]');
sub called($call, @args) { EVAL(q[my $how = &how; my $obj = class { method how(|c) { how(|c) } }.new; my $a = 1; my $pair = (a => 42); my $key = 'a'; my @keys = <a>; my @pairs = ($pair,); my %hash = a => 42; sub get-pair { (a => 42) }; ] ~ '(' ~ @args.map({ $call.subst('ARG', $_) ~ ',' }).join ~ ')').List }
sub all-are($call, @args, $want) { my @got = called($call, @args); my $i = @got.first({ $_ ne $want }, :k); $i.defined ?? Mismatch.new(got => @got[$i], :$want, how => $call.subst('ARG', @args[$i])) !! @got == @args }
law 'a pair written as an argument is a named one, however the sub is called', @calls, -> $call { all-are($call, @named, '0 |a') };
law 'in parentheses, with a key that is not a bare word, from a variable or from a call, it is positional', @calls.head(6).List, -> $call { all-are($call, @positional, '1 Pair|') };
law 'a sub that needs the name does not take the pair, nor the other way round', (('how(ARG)', '&how.(ARG)') X ('(:a)', '((:a))', '$pair', '"a" => 42', '$key => 42', '@keys => 42')).map(*.List).List, -> $call, $arg {
    my $src = 'my $how = &how; my $pair = (a => 42); my $key = "a"; my @keys = <a>; ' ~ $call.subst('ARG', $arg); ('wants a name' => throws-a({ EVAL 'sub how(:$a!) { $a }; ' ~ $src }), 'wants one argument' => EVAL('sub how($a) { $a.^name }; ' ~ $src) eq 'Pair') };
law 'an array of pairs is one argument, and a slip of it its pairs', (1 .. 20).list, -> $n { my sub one($x) { $x }; my sub all(**@x) { @x }; my @p = (^$n).map({ "k$_" => $_ });
    ('whole' => one(@p) ~~ Array && one(@p) eqv @p, 'count' => all(@p).elems == 1, 'slip' => all(|@p).elems == $n && so(all(|@p).all ~~ Pair), 'one pair' => $n > 1 || one(|@p) ~~ Pair) };

# ---- what a pair holds ----
my @contents = ('<a b c>', 3), ('<a b>', 2), ('{ a => 1, b => 2 }', 2), ('{ a => 1, b => 2, c => 3 }', 3), ('[1, 2, 3, 4]', 4), ('["x", <y z>]', 2), ('(1, 2)', 2), ('%(a => 1, b => 2)', 2);
law 'a list, an array or a hash written as the value of a pair, or as its key, stays whole', @contents, -> $src, $n { my ($want, $v1, $v2, $k) = |EVAL("($src), (key => $src).value, (:key($src)).value, ($src => 'value').key");
    ('=>' => equal(+$v1, $n) && $v1 eqv $want, ':key()' => equal(+$v2, $n) && $v2 eqv $want, 'key' => equal(+$k, $n) && $k eqv $want, 'as a string' => $want ~~ Hash || ~$v1 eq ~$want && ~$k eq ~$want) };
law 'a hash assigned a list of keys and values, whatever the white space and line ends between them', pairs-of(lists-of(@words, :n(40), :max(6)), (' ', "\n", "\n\n   ", "\t")).List, -> $ks, $gap { my %want = $ks.unique.map({ $_ => "v$_" });
    alike(EVAL('my %foo = (' ~ $gap ~ $ks.unique.map({ "'$_',{$gap}'v$_',{$gap}" }).join ~ '); %foo'), %want) };

# ---- <...> after something ----
law '<...> straight after a method without parentheses is a subscript of what it gives', int-lists(:n(40)), -> $l { my %h = abc => $l; my @l = $l.list; my class Boxed { has %.box }; my $o = Boxed.new(box => { k => $l });
    ('a hash' => alike($o.box<k>, $l), 'a Str' => throws-a({ @l.join<abc> }), 'a hash method' => alike(%h.Hash<abc>, $l)) };
law 'with a space before it, or without one where < is an operator, it is an error', ('({:a<1>, :b(2)} <1 2 3>)', '(1 | 3)<3', ':foo <1 2 3>', '[1, 2] <0>', '(1, 2) <a b>', '5 <1 2 3>').List, -> $src { throws-a({ EVAL $src }, X::Comp) };
law ':foo <3 is a comparison of a pair, which has no number', (1, 3, 10).List, -> $n { throws-a({ EVAL ":foo <$n" }, X::Multi::NoMatch) };
law 'parentheses followed by a space and < are a comparison', pairs-of((0 .. 9).list, (0 .. 9).list, :n(40)), -> $a, $b { ?(($a | $b + 10) < 5) === ($a < 5) && (($a + 1) < $b) === ($a + 1 < $b) };

# ---- names of types ----
law 'a class may be declared once, and again only after a stub', <A G Foo Task Quox>, -> $n {
    ('twice' => throws-a({ EVAL "my class $n \{ \}; my class $n \{ \}" }, X::Redeclaration), 'stub' => EVAL("my class $n \{ ... \}; my class $n \{ method v \{ 7 \} \}; $n.new.v") == 7, 'role' => throws-a({ EVAL "my role $n \{ \}; my class $n \{ \}" })) };
law 'an unknown type is an error wherever it is named', (('class B is NoC { }', X::Inheritance::UnknownParent), ('class D does NoE { }', X::InvalidType), ('my NoF $x;', Exception), ('sub f(NoF $x) { }', Exception), ('my NoF @x;', Exception), ('NoF.new', X::Undeclared::Symbols), ('my class Z { has NoF $.x }', Exception)).List, -> $src, $type { throws-a({ EVAL $src }, $type) };

# ---- pod ----
law 'a pod paragraph or block of any name is in $=pod with its text', <SEE-ALSO NAME foo Foo-Bar-Baz AUTHOR-S x1>, -> $name {
    my @pod := EVAL("\n=$name foo132339\n\n=begin $name\nhello, world!\n=end $name\n\n\$=pod"); my @mine = @pod.grep({ .?name eq $name });
    ('two' => equal(@mine.elems, 2), 'paragraph' => same-str(@mine[0].contents[0].contents[0], 'foo132339'), 'block' => same-str(@mine[1].contents[0].contents[0], 'hello, world!')) };

done-laws;
