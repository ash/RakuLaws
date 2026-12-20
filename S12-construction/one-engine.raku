# A law behind roast/S12-construction/destruction.t: DESTROY of a class and of its parent. When a collector runs is
# left to the implementation, so objects are made until one has been destroyed, for ten seconds at most.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

law 'DESTROY runs for what nobody has any more, once for each object, the class before its parent, and not for what is kept', (1, 3), -> $kept { my @log; my $lock = Lock.new; my $serial = 0; my int $round = 0;
    my class Parent { has $.n; submethod DESTROY { my $n = $!n; $lock.protect: { @log.push("parent $n") } } }; my class Child is Parent { submethod DESTROY { my $n = self.n; $lock.protect: { @log.push("child $n") } } };
    my @keep = (^$kept).map({ Child.new(n => $serial++) }); my $before = $lock.protect({ @log.elems }); my $end = now + 10;
    repeat { quietly $*VM.request-garbage-collection; Child.new(n => $serial++) for ^500 } until $lock.protect({ @log.elems }) >= 2 || now > $end;
    my @seen = $lock.protect({ @log.List }); my %child; my %parent; my $order = True; for @seen { my ($who, $n) = .words; if $who eq 'child' { %child{$n}++ } else { %parent{$n}++; $order &&= %child{$n}:exists } }
    ('not while it is there' => $before == 0, 'it ran' => +@seen >= 2, 'the class first' => $order, 'once' => so (|%child.values, |%parent.values).all == 1, 'the kept ones' => !@keep.grep({ %child{.n}:exists }) && @keep.map(*.n).List eqv (^$kept).List) };
law 'new takes attributes for a parent as Parent{ ... }, in any order', ((4, 5), (0, 'a'), (-1, 12)), -> $y, $x { my class P { has $.x; method set($v) { $!x = $v } }; my class C is P { has $.y }; my class G is C { };
    alike(EVAL('my @o = C.new(:$y, P{ :$x }), G.new(C{ :$y }, P{ :$x }), G.new(P{ :$x }, C{ :$y }), C.new(P{ x => $x }, :$y); @o.map({ (.y, .x) }).List'), (($y, $x) xx 4).List) };
law 'a method BUILD, which should be a submethod, makes the compiler say so', <Foo Bar>, -> $c { my $p = run $*EXECUTABLE, '-e', "class $c \{ method BUILD() \{ ... } }; print 'runs'", :out, :err; my $e = $p.err.slurp(:close); ('runs' => same-str($p.out.slurp(:close), 'runs'), 'BUILD' => $e.contains('BUILD'), 'submethod' => $e.contains('submethod')) };
law 'a class declared inside class C with the name C::D is C::C::D, and there is no C::D', <Artie Inner>, -> $d { state $i = 0; my $c = "LawOut{$i++}"; EVAL "our class $c \{ class {$c}::$d \{ } }"; ('C::C::D' => (EVAL "{$c}::{$c}::$d.new").defined, 'C::D' => throws-a { EVAL "{$c}::$d.new" }) };
law 'multi submethods BUILD of the roles of a class all run', (1, 2, 3), -> $n { alike(EVAL('my @ran; ' ~ (1 .. $n).map({ "my role RoleA$_ \{ multi submethod BUILD() \{ \@ran.push($_) } };" }).join(' ') ~ ' my class ClassA ' ~ (1 .. $n).map({ "does RoleA$_" }).join(' ') ~ ' { }; ClassA.new; @ran.sort.List'), (1 .. $n).List) };

done-laws;
