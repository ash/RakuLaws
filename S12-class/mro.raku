# Laws behind roast/S12-class/inheritance.t, inheritance-class-methods.t, mro-6e.t and roast/S12-introspection/parents.t
# Not covered: the :roles and :concretizations forms of .^mro, which are 6.e.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A hierarchy is a list: for each class the numbers of its parents, all of them declared before it.
sub hierarchy(Int $n) { (^$n).map(-> $i { my @left = ^$i; my @parents; for ^(rnd(4) min $i) { @parents.push: @left.splice(rnd(+@left), 1).Slip }; @parents.List }).eager.List }

# The C3 linearization of every class of a hierarchy, Nil where there is none.
sub merge(@lists) {
    my @queues = @lists.map({ [$_.list] }).grep(*.elems); my @out;
    while @queues {
        my $next = Nil;
        for @queues -> @q { my $head = @q[0]; next if @queues.grep(-> @r { so @r[1 .. *].grep(* == $head) }); $next = $head; last }
        return Nil without $next;
        @out.push($next);
        for @queues -> @q { @q.shift if @q[0] == $next }
        @queues .= grep(*.elems);
    }
    @out.List
}
sub linearize(@h) { my @l; for @h.kv -> $i, @p { my $broken = so @p.grep({ !@l[$_].defined }); my $m = $broken ?? Nil !! merge((|@p.map({ @l[$_] }), @p)); @l[$i] = $m.defined ?? ($i, |$m).List !! Any }; @l }

# The source of a hierarchy, in names of its own: H<hierarchy>x<class>. Each class has its own method, and some
# define the shared ones.
my $serial = 0;
sub source(@h, @who) {
    my $H = "H{++$serial}x";
    my @lines;
    for @h.kv -> $i, @p {
        my $is = @p.map({ " is $H$_" }).join;
        my $shared = @who[$i] ?? "method who \{ '$i' \}; method chain \{ ($i, |(callsame() // ())) \}; submethod sub \{ $i \}; " !! '';
        @lines.push: "my class $H$i$is \{ has \$.a$i = $i; method own$i \{ $i \}; $shared\}";
    }
    @lines.join("\n") ~ "\n(" ~ (^@h).map({ "$H$_" }).join(', ') ~ ',)'
}

my @good = (((), (), (0, 1), (), (), (), (2, 4, 0)), (1, 0, 1, 0, 1, 0, 0)), (((), (0,), (0,), (0,), (2, 1), (3,)), (1, 1, 0, 1, 0, 0)); my @bad;
while @good < 27 { my $h = hierarchy(2 + rnd(6)); my @l = linearize($h); if @l.grep({ !.defined }) { @bad.push($h) if @bad < 8 } else { @good.push: ($h, $h.map({ rnd(2) }).eager.List) } }
@bad.push(((), (0,), (0, 1)));                    # a class that lists a grandparent before the parent

my %made;
sub classes($case) { (%made{$case.raku} //= (EVAL source($case[0], $case[1])).List).list }
sub numbers(@types) { @types.map({ .^name.split('x').tail.Int }).List }
sub own-mro(\t) { t.^mro.grep({ .^name.starts-with('H') }).List }

law '.^mro is the C3 linearization, then Any and Mu', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]);
    ('C3' => alike(@c.map({ numbers(own-mro($_)) }).List, @l.List), 'Any and Mu' => so @c.map({ $_.^mro.tail(2).map(*.^name).join(' ') eq 'Any Mu' }).all, 'itself first' => so @c.map({ $_.^mro[0] === $_ }).all) };
law 'a hierarchy with no linearization cannot be declared', @bad, -> $h { throws-a({ EVAL source($h, 0 xx +$h) }) };
law '.^parents is the mro without the class itself; :local the ones written down', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]);
    ('default' => alike(@c.map({ numbers($_.^parents) }).List, @l.map({ $_[1 .. *].List }).List), 'all' => alike(@c.map({ $_.^parents(:all).map(*.^name).List }).List, @c.map({ $_.^mro[1 .. *].map(*.^name).List }).List),
     'local' => alike(@c.map({ numbers($_.^parents(:local).grep({ .^name.starts-with('H') })) }).List, $case[0].map(*.List).List)) };
law '~~, .isa and .^isa hold exactly for the classes of the mro', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]); my @wrong;
    for ^@c X ^@c -> ($i, $j) { my $want = so @l[$i].grep(* == $j); my $o = @c[$i].new; @wrong.push("$i $j") unless (@c[$i] ~~ @c[$j]) === $want && ($o ~~ @c[$j]) === $want && ?@c[$i].^isa(@c[$j]) === $want && ?$o.isa(@c[$j]) === $want };
    alike(@wrong.List, ()) };
law 'a method comes from the first class of the mro that has it', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]); my @who = $case[1].list;
    alike((^@c).map({ (try @c[$_].new.who) // 'none' }).List, @l.map({ ($_.first({ @who[$_] }) // 'none').Str }).List) };
law 'callsame walks the rest of the mro in order', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]); my @who = $case[1].list;
    alike((^@c).map({ ((try @c[$_].new.chain) // ()).List }).List, @l.map({ $_.grep({ @who[$_] }).List }).List) };
law '.* calls every method of the mro in order, .+ the same or throws, .? the first', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]); my @who = $case[1].list; my @want = @l.map({ $_.grep({ @who[$_] }).map(*.Str).List });
    ('.*' => alike(@c.map({ $_.new.*who.List }).List, @want.List), '.+' => alike(@c.map({ ((try $_.new.+who.List) // ()).List }).List, @want.List), '.?' => alike(@c.map({ ($_.new.?who // 'none') }).List, @want.map({ $_[0] // 'none' }).List)) };
law '.can lists a method once for each class of the mro that has it', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]); my @who = $case[1].list;
    ('who' => alike(@c.map({ $_.can('who').elems }).List, @l.map({ $_.grep({ @who[$_] }).elems }).List), 'own' => alike(@c.map(-> \c { (^@c).map({ c.can("own$_").elems }).List }).List, @l.map(-> $m { (^@c).map(-> $j { +so $m.grep(* == $j) }).List }).List)) };
law 'a submethod is called on its own class only', @good, -> $case { my @c = classes($case); my @who = $case[1].list; alike((^@c).map({ (try @c[$_].new.sub) // -1 }).List, (^@c).map({ @who[$_] ?? $_ !! -1 }).List) };
law 'an object has the attributes of every class of its mro, each from its own class', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]);
    ('names' => alike(@c.map({ $_.^attributes.map(*.name).sort.List }).List, @l.map({ $_.map({ "\$!a$_" }).sort.List }).List), 'order' => alike(@c.map({ $_.^attributes.map(*.name).List }).List, @l.map({ $_.map({ "\$!a$_" }).List }).List),
     'values' => so (^@c).map(-> $i { my $o = @c[$i].new; so @l[$i].map({ $o."a$_"() == $_ }).all }).all, 'given' => so (^@c).map(-> $i { my $o = @c[$i].new(|%(@l[$i].map({ "a$_" => -$_ }))); so @l[$i].map({ $o."a$_"() == -$_ }).all }).all) };

# The same with Class::method and with the parents of the core types.
law 'a qualified call starts at the class named',  [1], -> $ { my class A { method m { 'A' }; method me { self } }; my class B is A { method m { 'B' }; method up { self.A::m } }; my class C is B { method m { 'C' } }; my class Not { method m { 'Not' } }; my $o = C.new;
    ('direct' => $o.A::m eq 'A' && $o.B::m eq 'B' && $o.C::m eq 'C', 'inside' => $o.up eq 'A', 'self' => $o.A::me === $o, 'unrelated' => throws-a({ $o.Not::m }, X::Method::InvalidQualifier)) };
law 'the core types end in Any and Mu, and match every type of their mro', (Int, Str, Num, Rat, Array, Hash, List, Bool, Sub, Method, Block, Regex, Match, Set, BagHash, IntStr, Date, DateTime, Failure, Grammar), -> \t {
    ('last' => alike(t.^mro.tail(2).map(*.^name).List, ('Any', 'Mu')), 'match' => so t.^mro.map({ t ~~ $_ }).all, 'parents' => alike(t.^parents(:all).map(*.^name).List, t.^mro[1 .. *].map(*.^name).List), 'unique' => equal(t.^mro.map(*.^name).unique.elems, t.^mro.elems)) };
law 'a class that is Mu has Mu alone above it',    [1], -> $ { my class D is Mu { }; D !~~ Any && D ~~ Mu && alike(D.^mro.map(*.^name).List, ('D', 'Mu')) && D.new.defined };
law 'a child of Array or Hash is one, with its own methods', int-lists(:n(60)), -> $l { my class Stack is Array { method top { self[*-1] }; method summary { self.join(', ') } }; my class Dict is Hash { method names { self.keys.sort.join(' ') } };
    my $s = Stack.new; $s.push($_) for $l.list; my $d = Dict.new; $d{"k$_"} = $_ for $l.list; my @a := Stack.new(|$l);
    ('elems' => equal($s.elems, $l.elems), 'own' => same-str($s.summary, $l.join(', ')), 'type' => $s.WHAT === Stack && $s ~~ Array, 'top' => !$l || $s.top == $l[*-1], 'hash' => same-str($d.names, $l.map({ "k$_" }).unique.sort.join(' ')), 'new with values' => alike(@a.List, $l.List)) };

table 'core-mro', (Int, Str, Num, Rat, Complex, Array, Hash, List, Map, Seq, Bool, Sub, Method, Block, Regex, Match, Set, SetHash, Bag, IntStr, Date, DateTime, Instant, Duration, Failure, Grammar, Pair, Range, Promise, Supply, IO::Path, Version, Signature), -> \t { t.^mro.map(*.^name).join(' ') };

# The same on the classes themselves, with no object made.
law 'a method called on the class comes from the first class of the mro that has it', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]); my @who = $case[1].list;
    ('shared' => alike((^@c).map({ (try @c[$_].who) // 'none' }).List, @l.map({ ($_.first({ @who[$_] }) // 'none').Str }).List), 'own' => so (^@c).map(-> $i { so @l[$i].map({ @c[$i]."own$_"() == $_ }).all }).all) };

law '.^parents in every form, asked of the class and of an object, gives the classes themselves', @good, -> $case { my @c = classes($case); my @l = linearize($case[0]); my &are = -> @got, @want { @got == @want && so((^@want).map({ @got[$_].WHAT =:= @want[$_].WHAT }).all) }; my @wrong;
    for @c.kv -> $i, \c { my @up = @l[$i][1 .. *].map({ @c[$_] }); my @own = $case[0][$i].map({ @c[$_] }); my @all = |@up, Any, Mu; for c, c.new -> \x { my $who = x.defined ?? 'object' !! 'class'; @wrong.push("$who :all") unless are(x.^parents(:all), @all); @wrong.push("$who :excl") unless are(x.^parents(:excl), @up); @wrong.push($who) unless are(x.^parents, @up); @wrong.push("$who :local") unless !@own || are(x.^parents(:local), @own) } }
    ('class :all', 'object :all', 'class :excl', 'object :excl', 'class', 'object', 'class :local', 'object :local').map(-> $w { $w => !@wrong.first($w).defined }).List };
my @chains = (1 => <Int Cool Any Mu>, 'x' => <Str Cool Any Mu>, 1.5 => <Rat Cool Any Mu>, 1e0 => <Num Cool Any Mu>, 1i => <Complex Cool Any Mu>, (True) => <Bool Int Cool Any Mu>, (1, 2) => <List Cool Any Mu>, [1, 2] => <Array List Cool Any Mu>, %(a => 1) => <Hash Map Cool Any Mu>, (1 .. 2) => <Range Cool Any Mu>, set(1) => <Set Any Mu>, v1.2 => <Version Any Mu>, X::AdHoc.new => <X::AdHoc Exception Any Mu>, sub { } => <Sub Routine Block Code Any Mu>, Date.new(2020, 1, 1) => <Date Any Mu>).map({ (.key, .value).item }).List;
law 'the parents of the core types, asked of the value and of the type', @chains, -> $t { my ($v, $chain) = $t.list; my \T = $v.WHAT; my @up = $chain[1 .. *]; ('type' => alike(T.^mro.map(*.^name).List, $chain.List), 'parents of the value' => alike($v.^parents(:all).map(*.^name).List, @up.List), 'parents of the type' => alike(T.^parents(:all).map(*.^name).List, @up.List), 'the types themselves' => $v.^parents(:all)[*-1] =:= Mu && $v.^parents(:all)[*-2] =:= Any) };

done-laws;
