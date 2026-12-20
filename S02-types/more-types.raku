# Laws behind roast/S02-types/{declare,set,nil,type,whatever,isDEPRECATED}.t, S32-str/encode.t and S29-context/eval.t: types of the
# synopses that a variable can be declared with, hyper operators on a Set, Nil as an argument, and other small questions.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @types = <Bit Integral Matcher Ordering KeyExtractor Comparator OrderingPair complex rat bit buf num16>;
law 'a variable can be declared with any type that the synopses name, and is of that type', @types, -> $t { EVAL "my $t \$x; \$x.VAR.of === $t && \$x ~~ $t" };
law 'and the number types among them take a number', (Bit => 1, Integral => 5, complex => 1.3, rat => 7/4, bit => 1, num16 => 1.5e0), -> $p { my $v = $p.value; EVAL "my {$p.key} \$x = \$v; \$x ~~ {$p.key} && \$x == \$v" };

my @sets = int-lists(:n(40)).map(*.List).List;
my %operators = '+' => { $^a + $^b }, '*' => { $^a * $^b }, '-' => { $^a - $^b };
law 'Set »+» Int is the Set of the results, so are the other operators', (@sets X (-6, 0, 6) X %operators.keys.sort).map(*.List).List, -> $l, $n, $op { my $s = set($l); (EVAL "\$s »$op» \$n") eqv set($l.map({ %operators{$op}($_, $n) })) };
law 'Str «~« Set puts the text before each element', (('a', '', 'zz') X (<pple bbot rmadillo>, <x>, ())).map(*.List).List, -> $t, $l { my $s = set($l); (EVAL '$t «~« $s') eqv set($l.map($t ~ *)) };
law '-« Set and Set».method go to each element', @sets, -> $l { my $s = set($l); ('-«' => (EVAL '-« $s') eqv set($l.map(-*)), '».pred' => $s».pred eqv set($l.map(*.pred)), '».abs' => $s».abs eqv set($l.map(*.abs))) };
law 'two Sets have no order, so » « between them is refused', (@sets Z @sets.reverse).grep({ .[0] && .[1] }).map(*.List).List, -> $l, $m { throws-a { my $r = set($l) »+« set($m); $r.sink } };

law 'for an optional one it stands for nothing: the type or the default comes in', (('Int $x?', Int), ('Str $x?', Str), ('$x = 123', 123), ('Int $x = 5', 5)), -> $p, $want { my $z is default(Nil); alike(EVAL("my sub f($p) \{ \$x }; my \\nil = Nil; (f(nil), f(\$z))"), ($want, $want)) };
law 'a native num can be given Nil: it is a number all the same', <num num32 num64>, -> $t { (EVAL "my $t \$x = Nil; \$x") ~~ Num };
law '* takes any value and forgets it', (0, 5, 'a', (1, 2), Int), -> $v { alike(EVAL('my $before = 1; my $w = $v; * = $w; ($before, $w)'), (1, $v)) };
law '.encode with a normalization form encodes the text in that form', (('ä', 'a', 'Ångström', 'ẛ̣', 'résumé', '한') X <C D KC KD>).map(*.List).List, -> $s, $f { my $u = $s."NF$f"(); alike($s.encode('UTF-8', $f).list.List, $u.list.map({ |Uni.new($_).Str.encode('UTF-8').list }).List) };
law 'a Buf of source can be evaluated by its method EVAL', ('42', "'møp'", '1 + 2', '(1, 2, 3).sum'), -> $t { alike($t.encode('UTF-8').EVAL, EVAL($t)) };

my @messages = ('', "'Fnorkle.new'", "'something.else'");
law 'a class that is DEPRECATED: the report names its new, once for all calls, and what to use instead', (@messages X (1, 2, 3)).map(*.List).List, -> $m, $n { state $i = 0; $i++; my $c = "OldClass$i"; Deprecation.report;
    EVAL "class $c is DEPRECATED{ $m ?? "(\"$m\")" !! '' } \{ }; $c.new for ^$n; 1"; my $r = Deprecation.report.Str;
    ('one' => ?($r ~~ /^ 'Saw 1 occurrence of deprecated code'/), 'name' => $r.contains("Method new (from $c) seen at:"), 'instead' => $r.contains("Please use { $m || 'something else' } instead.")) };

done-laws;
