# Laws behind the single cases of roast/S12-introspection: WHAT.t, attributes.t, can.t, definite.t, meta-class.t, methods.t, roles.t and walk.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(5)), ints(:n(20));
my @values = flat @ints, strings(:n(20)), small-rats(:n(10)), True;

# Types and containers.
law 'a child of Array or Hash without a type holds Any', (0 .. 5).list, -> $i { my class A is Array { }; my class H is Hash { }; my $a = A.new; my $h = H.new; ('Array' => $a.WHAT === A && $a[$i].WHAT === Any, 'Hash' => $h.WHAT === H && $h{$i}.WHAT === Any, 'empty' => !$a.elems && !$h.elems) };
law 'DEFINITE, WHAT and HOW on a name bound to a variable leave it a variable', @values, -> $x { my $v = 0; my Mu \w = $v; w.DEFINITE; w.WHAT; w.HOW; w = $x; my $n; ('assigned' => same($v, $x), 'DEFINITE' => w.DEFINITE === True && $n.DEFINITE === False && $n.WHAT.DEFINITE === False) };
use NativeCall;
class AStruct is repr('CStruct') { has int32 $.i }; class APointer is repr('CPointer') { }; class Plain { has $.a }
law 'REPR is the name of the representation',      (Plain => 'P6opaque', Int => 'P6opaque', Any => 'P6opaque', AStruct => 'CStruct', APointer => 'CPointer').map({ (::(.key), .value) }).List, -> \t, $name { same-str(t.REPR, $name) && (t === Int | Any || same-str(t.new.REPR, $name) || t === APointer) };
law 'a meta-object has a meta-object and a gist; given arguments, HOW is refused', <Int Str Any Bool Plain>, -> $n { my \t = ::($n); ('HOW.HOW' => !exception-of({ t.HOW.HOW.HOW }).defined, 'gist' => t.HOW.gist.contains('HOW'), 'arguments' => throws-a({ EVAL "{$n}.HOW(Int)" }, X::Syntax::Argument::MOPMacro)) };
law 'a package has no version and no authority, a module has', <1.2.3 0.1>, -> $v { my \p = EVAL "my package PV\{$v.trans('.' => '_')}:ver<$v>:auth<me> \{ \}".subst("\{$v.trans('.' => '_')}", $v.trans('.' => '_')); my \m = EVAL "my module MV{$v.trans('.' => '_')}:ver<$v>:auth<me> \{ \}";
    ('package' => throws-a({ p.^ver }, X::Method::NotFound) && throws-a({ p.^auth }, X::Method::NotFound), 'module' => alike(m.^ver, Version.new($v)) && same-str(m.^auth, 'me')) };
law 'metamethods at BEGIN time, inside the class', <Aclass Long::Name>, -> $n { same-str(EVAL("my class $n \{ method m \{ BEGIN {$n}.^name \} \}; {$n}.m"), $n) };
law 'add_method takes a method, not the list that can gives', @values, -> $x { my (\A, \B) = (1, 2).map({ my $t := Metamodel::ClassHOW.new_type(name => "Add$_"); $t.^add_method('foo', method { $x }); $t.^compose; $t }); A.^add_method('bar', A.^can('foo')[0]); B.^add_method('bar', B.^can('foo')) if B.^can('foo') ~~ Positional; ('method' => same(A.new.bar, $x), 'list' => throws-a({ B.new.bar })) };

# can, lookup, find_method.
class Dog { method bark { 'bow' } }; class Puppy is Dog { method bark { 'yap' } }
law 'a name that is there and a name that is not, by can, ^can, HOW.can, lookup and find_method, on a value and its type', (('foo', 'split', True), ('foo', 'hazcheezburger', False), (5, 'split', True), (5, 'abs', True), (5, 'nosuch', False), ([1], 'push', True), ([1], 'nosuch', False), (Dog.new, 'bark', True), (Puppy.new, 'bark', True), (Dog.new, 'w00f', False)), -> $v, $n, $there { my \t = $v.WHAT;
    ('can' => ?$v.can($n) === $there && ?t.can($n) === $there, '^can' => ?$v.^can($n) === $there && ?t.^can($n) === $there, 'HOW.can' => ?$v.HOW.can($v, $n) === $there && ?t.HOW.can(t, $n) === $there, 'lookup' => t.^lookup($n).defined === $there, 'find_method' => t.^find_method($n).defined === $there, 'a list' => $v.can($n) ~~ Positional && t.can($n) ~~ Positional) };
law 'the list of can names the method when it is made a string', <split flip chars uc>, -> $n { my $s = quietly ~Str.can($n); $s.contains($n) && $s.words.all eq $n };

# Attributes.
class Attr { has Str $.s = 'a text'; has Int $!code = $*NOSUCH // 42; has $.none is rw; has Str @.list; has Int %.map; method code { $!code } }
law '.build of an attribute is its default: the value, code that makes it, or nothing', (1,), -> $ { my %a = Attr.^attributes.map({ .name => $_ }); ('a value' => same(%a<$!s>.build, 'a text'), 'code' => %a<$!code>.build ~~ Code && equal(%a<$!code>.build.(Attr, $_), 42), 'nothing' => !%a<$!none>.build, 'used' => equal(Attr.new.code, 42) && same(Attr.new.s, 'a text')) };
law 'the type of a typed array or hash attribute is the role with its type', (1,), -> $ { my %a = Attr.^attributes.map({ .name => $_ }); ('array' => same-str(%a<@!list>.type.gist, '(Positional[Str])') && %a<@!list>.type === Positional[Str], 'hash' => same-str(%a<%!map>.type.gist, '(Associative[Int])') && %a<%!map>.type === Associative[Int], 'scalars' => same-str(%a<$!s>.type.gist, '(Str)') && same-str(%a<$!none>.type.gist, '(Mu)')) };
law 'the gist of an Attribute is its type and its name', ((Int, Str, Rat) X <test-name $!x @!list>).List, -> \t, $n { same-str(Attribute.new(:name($n), :type(t), :package<Foo>).gist, "{t.^name} $n") };
law 'the attributes of Attribute itself have a name, a gist and a raku', (^3).list, -> $i { my $a = Attribute.^attributes[$i]; my $n = $a.name; ('name' => so($n ~~ /^ '$!' \w+ $/), 'Str' => same-str($a.Str, $n), 'gist' => so($a.gist ~~ /^ \w+ ' ' $n $/), 'raku' => same-str($a.raku, 'BOOTSTRAPATTR.new')) };
law 'the container of a sized array attribute has the shape',  (1 .. 5).list, -> $n { my \c = EVAL "class \{ has \@.a[$n] \}"; alike(c.^attributes[0].container.shape, ($n,)) };
law 'a Proxy put in an attribute by set_value is what the accessor of the class hands out', pairs-of(@values, @values), -> $x, $y { my class R { has $!a }; R.^add_multi_method('a', method () is rw { self.^attributes.head.get_value(self) }); R.^compose; my $value = $x; my ($fetched, $stored) = 0, 0; my $c = R.new;
    $c.^attributes.head.set_value($c, Proxy.new(FETCH => -> $ { $fetched++; $value }, STORE => -> $, \new { $stored++; $value = new })); my $read = same($c.a, $x); my $f = $fetched; my $s = $stored; my $said = $c.a = $y;
    ('read' => $read, 'FETCH called, STORE not' => $f > 0 && $s == 0, 'stored' => same($value, $y) && $stored == 1, 'read again' => same($c.a, $y), 'the assignment' => same($said, $y)) };

# Methods.
class Ret { method a($param --> Any) { }; method b($param) of Num { }; method c($param) returns Int { }; method d(--> Str) { }; multi method e($x) { }; multi method e($x, $y) { } }; class Kid is Ret { }
law 'returns and of of a method, declared by -->, of or returns', ((a => Any), (b => Num), (c => Int), (d => Str)).map({ (.key, .value) }).List, -> $n, \t { my @own = Ret.^methods(:local).grep(*.name eq $n); my @inherited = Kid.^methods.grep(*.name eq $n); ('one' => @own.elems == 1 && @inherited.elems == 1, 'returns' => @own[0].returns === t && @inherited[0].returns === t, 'of' => @own[0].of === t && @inherited[0].of === t, 'parameter' => $n eq 'd' || @own[0].signature.raku.contains('$param'), 'not a dispatcher' => !@own[0].is_dispatcher) };
law 'the methods of code and signatures have a gist and a raku', (Sub, Method, { $^a }, :(Int), &say, Attr.^lookup('code')), -> $c { my @m = $c.^methods; @m.elems > 0 && @m.gist.chars > 0 && @m.raku.chars > 0 && so(@m.map(*.gist.chars).all > 0) };

# Roles in order.
role Ra { }; role Rb { }; role Rc { }; class Ca does Ra does Rb { }; class Cb is Ca does Rc { }; class Cc is Cb { }
law 'the roles of the class come before those of its parent; a pun shows those of its role', (1,), -> $ { my role A { }; my role B does A { }; ('own first' => Cb.^roles[0] === Rc && Cb.^roles.elems == 3 && alike(Cb.^roles[1, 2].map(*.^name).sort.List, <Ra Rb>), 'local' => Cb.^roles(:local).elems == 1 && Cb.^roles(:local)[0] === Rc && !Cc.^roles(:local) && Ca.^roles(:local).elems == 2, 'a list' => Cb.^roles ~~ Positional, 'a pun' => alike(B.new.^roles.map(*.^name).sort.List, <A B>) && alike(B.new.^roles(:!transitive).map(*.^name).List, ('B',))) };

# WALK.
class Wa { method m { 'A' }; method few { |(1, 2, 3) } }; class Wb { method m { 'B' } }; class Wc is Wa is Wb { method m { 'C' }; method n { 'only n' }; submethod sn { 'only sn' } }; class Wd is Wa { method m { 'D' }; method few { ('a', 'b', 'c') } }; class We is Wc is Wd { method m { 'E' } }
law 'WALK by :include and :omit together, and on a type object', (Wa, Wb, Wc, Wd, We), -> \t { my $o = t.new; my @all = $o.WALK(:name<m>).map({ $_($o) }).List; my &in = { .^name ~~ /<[cde]>$/ }; my &out = { .^can('n') };
    ('both' => alike($o.WALK(:name<m>, :include(&in), :omit(&out)).map({ $_($o) }).List, @all.grep('D').List), 'include' => alike($o.WALK(:name<m>, :include(&in)).map({ $_($o) }).List, @all.grep({ $_ eq any <C D E> }).List), 'type object' => alike(t.WALK(:name<m>).map({ $_(t) }).List, @all.List), 'WalkList' => $o.WALK(:name<m>) ~~ WalkList && $o.WALK('nosuch') ~~ WalkList) };
law 'WALK finds a method or submethod that one class has, once', (1,), -> $ { my $o = We.new; my @m = $o.WALK(:name<n>); my @s = Wc.new.WALK(:name<sn>); ('method' => @m.elems == 1 && same-str(@m[0]($o), 'only n'), 'submethod' => @s.elems == 1 && same-str(@s[0](Wc.new), 'only sn') && $o.WALK(:name<sn>).elems == 1, 'core' => same-str(Grammar.WALK(:name<parse>)[0].name, 'parse')) };
law 'a Slip that a method returns stays one element of the walk', (1,), -> $ { my @r = We.new.WALK('few')().List; ('elems' => equal(@r.elems, 2), 'Slip' => @r[1] ~~ Slip && alike(@r[1].List, (1, 2, 3)), 'list' => alike(@r[0].List, <a b c>)) };

# The same questions to the type and to the object, for classes made here.
law 'Array[T].new and Hash[T].new are of that type, and what they do not hold is T', (Int, Str, Rat, Num, Bool, Pair, Any), -> \t { my $a = Array[t].new; my $h = Hash[t].new; my $k = Hash[t, Str].new; ('Array' => $a.WHAT === Array[t] && $a.of === t, 'Hash' => $h.WHAT === Hash[t] && $h.of === t, 'with keys' => $k.WHAT === Hash[t, Str] && $k.keyof === Str, 'elements' => $a[0].WHAT === t && $a[7].WHAT === t && $h<a>.WHAT === t && $k<a>.WHAT === t, 'filled' => Array[t].new(t, t).WHAT === Array[t]) };
law 'DEFINITE of a variable is that of its value: not set, set, emptied', @values, -> $x { my class Odd { method DEFINITE { 'own' } }; my $v; my Int $i; my @a; my %h; my $before = $v.DEFINITE; $v = $x; my $set = $v.DEFINITE; $v = Nil; my $again = $v.DEFINITE; $i = 5; my $int = $i.DEFINITE; $i = Int;
    ('not set' => $before === False, 'set' => $set === True && $int === True, 'emptied' => $again === False && $i.DEFINITE === False, '@ and %' => @a.DEFINITE === True && %h.DEFINITE === True, 'quoted, on the class' => Odd."DEFINITE"() eq 'own' && Odd.DEFINITE === False) };
class Can0 { method bark { 'a0' }; method solo { 'solo' } }; class Can1 is Can0 { method bark { 'b1' } }; class Can2 is Can1 { method two { 2 } }; class Can3 is Can2 { method bark { 'c3' } }; class Alone { method bark { 'alone' } }
my %barks = Can0 => <a0>, Can1 => <b1 a0>, Can2 => <b1 a0>, Can3 => <c3 b1 a0>, Alone => <alone>;
law 'can and ^can, on the class and on the object, give the methods of the mro in order, and each can be called', (Can0, Can1, Can2, Can3, Alone), -> \t { my @want = |%barks{t.^name}.list; my $o = t.new; my &run = -> $list { my $n = 0; my @r; for $list.list -> $m { $n++; @r.push($m($o)) }; $n == @want && @r eqv @want };
    ('class.can' => run(t.can('bark')), 'object.can' => run($o.can('bark')), 'class.^can' => run(t.^can('bark')), 'object.^can' => run($o.^can('bark')), 'first' => same-str(t.can('bark')[0](t), @want[0]) && same-str($o.can('bark')[0]($o), @want[0]), 'inherited' => equal(t.can('solo').elems, +(t ~~ Can0)) && equal($o.can('solo').elems, +(t ~~ Can0)), 'nosuch' => !t.can('nosuch') && !$o.can('nosuch')) };
my @isa = (Can0, Can1, Can2, Can3, Alone, Int, Cool, Any);
law 'HOW.isa, ^isa and HOW.can say the same of classes made here and of the core', (^@isa X ^@isa).List, -> ($i, $j) { my \t = @isa[$i]; my \u = @isa[$j]; my $is = so t.^mro.map({ $_ === u }).any; ('HOW.isa' => ?t.HOW.isa(t, u) === $is, 'HOW( ).isa' => ?HOW(t).isa(t, u) === $is, '^isa' => ?t.^isa(u) === $is, 'itself' => ?t.HOW.isa(t, t), 'HOW.can' => ?t.HOW.can(t, 'bark') === ?(t ~~ Can0 | Alone) && ?HOW(t).can(t, 'bark') === ?(t ~~ Can0 | Alone)) };

# Chains of one to four classes, each with some of four methods: a plain one, a multi with two candidates, a private one, or none.
my @names = <foo bar baz qux>; my $chains = 0;
my @chains = (^25).map({ my $c = ++$chains; my @spec = (^(1 + rnd(4))).map({ @names.map({ one-of(<only multi private none none>) }).List }).List;
    my $src = @spec.kv.map(-> $i, $s { "my class Ch{$c}x$i {$i ?? "is Ch{$c}x{$i - 1}" !! ''} \{ " ~ (^4).map(-> $k { my $n = @names[$k]; given $s[$k] { when 'only' { "method $n \{ $i \}" }; when 'multi' { "multi method $n\(Int) \{ $i \}; multi method $n\(Str) \{ $i \}" }; when 'private' { "method !$n \{ \}" }; default { '' } } }).grep(?*).join('; ') ~ ' }' }).join('; ');
    (@spec, (EVAL "$src; ({(^@spec).map({ "Ch{$c}x$_" }).join(', ')},)").List).item }).List;
law '^methods lists the methods of each class from the child up, a multi once and as a dispatcher, no private ones, of the class and of the object', @chains, -> $c { my ($spec, $classes) = $c.list; my $top = $classes.end;
    my &mine = -> @m { @m.grep({ .name.subst('!', '') eq any(@names) }).map({ .name => ?.is_dispatcher }).List }; my &want = -> $i { (^4).grep({ $spec[$i][$_] eq 'only' | 'multi' }).map({ @names[$_] => ($spec[$i][$_] eq 'multi') }).sort.List }; my @want = (0 .. $top).map({ want($_) }).List; my &grouped = -> @got { my @left = |@got; alike((0 .. $top).reverse.map(-> $i { @left.splice(0, @want[$i].elems min @left.elems).sort.List }).List, @want.reverse.List) && !@left };
    my \t = $classes[$top]; ('local' => so((0 .. $top).map({ alike(mine($classes[$_].^methods(:local)).sort.List, @want[$_]) }).all), 'local, object' => so((0 .. $top).map({ alike(mine($classes[$_].new.^methods(:local)).sort.List, @want[$_]) }).all), 'all' => grouped(mine(t.^methods)), 'object' => grouped(mine(t.new.^methods)), ':all' => grouped(mine(t.^methods(:all)))) };

done-laws;
