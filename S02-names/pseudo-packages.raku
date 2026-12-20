# Laws behind roast/S02-names/pseudo-6d.t, pseudo-6e.t, caller.t, our.t, strict.t, symbolic-deref.t, dynamic-scope.t, is_dynamic.t,
# identifier.t and name.t: what CORE::, PROCESS::, GLOBAL::, OUR::, DYNAMIC::, UNIT:: and SETTING:: reach, binding through them,
# chains of them, the pragmas dynamic-scope and strict, dynamic parameters, and the names of operators and variables.
# Not covered: binding with ::=, and binding a dynamic variable through DYNAMIC::, which Rakudo does not have.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }
my @ints  = ints(:n(50)).grep(*.abs < 2 ** 60).List;
my @two   = (|((3, 5), (42, 43), (110, 112), (113, 114), (42, 23), (42, 666)), |pairs-of(@ints, @ints, :n(40)).grep({ .[0] != .[1] })).List;
my @words = words-domain(:n(30));
my $serial = 0;

# ---- PROCESS::, GLOBAL::, OUR:: ----
package LawsInside { our @is = $PROCESS::IN === $*IN, PROCESS::.<$IN> === $*IN, PROCESS::<$IN> === $*IN, $::('PROCESS')::IN === $*IN, $PROCESS::OUT === $*OUT, PROCESS::.<$ERR> === $*ERR, $::('PROCESS')::OUT === $*OUT, PROCESS::<$OUT> === $*OUT }
law 'PROCESS:: holds the $* variables, read in every spelling and also inside a package', @LawsInside::is.keys.List, -> $i { @LawsInside::is[$i] };
law 'a variable assigned in PROCESS:: is a $* variable for everyone, a new one or an old one', @ints.head(15).List, -> $v { my sub seen() { ($*LAWS-NEW-A, $*LAWS-NEW-B, $*PROGRAM-NAME) }; my $was = $*PROGRAM-NAME; my $before = ::('$*LAWS-NEVER').defined;
    $PROCESS::LAWS-NEW-A = $v; $PROCESS::LAWS-NEW-B = $v + 1; $PROCESS::PROGRAM-NAME = "otter $v"; my $got = seen().map(*<>).List.eager; $PROCESS::PROGRAM-NAME = $was; !$before && $got eqv ($v, $v + 1, "otter $v") && $*PROGRAM-NAME eq $was };
law 'GLOBAL:: has no built-in in it',                  <&say &abs Int Str &print &sort>, -> $n { !(GLOBAL::{$n}:exists) && !GLOBAL::{$n}.defined && ($n !~~ /^\&/ || !EVAL("\&GLOBAL::{$n.substr(1)}").defined) };
law 'a variable of a package that is not there yet makes the package, by assignment or by binding', @two.head(15).List, -> $x, $y { my @got; my $own = $y; $OUR::LawsAutoA::x = $x; @got.push: OUR::LawsAutoA.WHO.<$x>; $OUR::LawsAutoB::x := $own; @got.push: OUR::LawsAutoB.WHO.<$x>; @got eqv [$x, $y] };
law 'an our sub declared in an EVAL is in the package, and not a name of the code around it', @ints.head(15).List, -> $v { my $f = 'eval-born-' ~ ('a' .. 'z').list[$serial++ % 26] ~ ('a' .. 'z').list[$serial div 26]; EVAL("our sub $f \{ $v \}"); throws-a({ EVAL "{$f}()" }, X::Undeclared::Symbols) && EVAL("\&OUR::{$f}()") === $v && &::("OUR::$f")() === $v };
law 'an our sub with the name of an enum value leaves the value, and is reached through OUR::', <aa bb cc>, -> $n { my $k = <aa bb cc>.first($n, :k); my $src = "my enum ('E' ~ 'n') <aa bb cc>; ".subst("('E' ~ 'n')", 'En'); my $r = EVAL($src ~ "EVAL 'our sub $n \{ \"sub $n\" \}'; (+$n, \&OUR::{$n}.defined ?? \&OUR::{$n}() !! 'nothing')"); ('value' => $r[0] == $k, 'sub' => same-str($r[1], "sub $n")) };
our $counter-seen = 0;
law 'a class made in an EVAL changes an our variable of the program and is in OUR::', (1 .. 10).list, -> $k { my $c = "LawsBorn$k"; $counter-seen = $k; EVAL("class $c \{ \$GLOBAL::counter-seen++ \}"); $counter-seen == $k + 1 && ::("OUR::$c").new ~~ ::("OUR::$c") && ::("OUR::$c").^name eq $c };
law 'a lexical class of an inner block is not seen from outside it, by any spelling', @words.head(15).List, -> $w { my $c = 'In' ~ $w; my sub seen($name) { (try EVAL("\{ my class $c \{ method v \{ 15 \} \} \}; {$name}.v")) eqv 15 };
    ('MY::' => !seen("MY::$c"), 'MY::.{}' => !seen("MY::.\{'$c'\}"), 'LEXICAL::' => !seen("LEXICAL::$c"), 'LEXICAL::.{}' => !seen("LEXICAL::.\{'$c'\}"), 'inside' => EVAL("\{ my class $c \{ method v \{ 15 \} \}; MY::{$c}.v + LEXICAL::.\{'$c'\}.v + LEXICAL::{$c}.v \}") == 45) };
law 'the root :: knows the pseudo-packages',           <MY OUR CORE PROCESS OUTER OUTERS LEXICAL CALLER CALLERS DYNAMIC UNIT SETTING>, -> $p { (::{$p}:exists) };

# ---- CORE:: ----
law 'CORE::.keys lists the built-ins',                 [1], -> $ { my $k = CORE::.keys.Set; ('subs' => so $k{<&say &abs &print &sort &none>}.all, 'types' => so $k{<Int Str Rat Array Hash Exception>}.all, 'operators' => so $k{('&infix:<+>', '&prefix:<->', '&infix:<~>')}.all, 'not mine' => !$k<@ints> && !$k<&str-is>) };
# Each rebinds a built-in and puts it back.
my @rebind = '&CORE::NAME := $new; my $seen = &NAME =:= $new; &CORE::NAME := $old; $seen && &NAME =:= $old', 'CORE::.<&NAME> := $new; my $seen = &NAME =:= $new; CORE::.<&NAME> := $old; $seen && &NAME =:= $old',
    'my $c = "CORE"; &::($c)::NAME := $new; my $seen = &NAME =:= $new; &::($c)::NAME := $old; $seen && &NAME =:= $old', 'CORE::{"&NAME"} := $new; my $seen = &NAME =:= $new && CORE::<&NAME> =:= $new && &CORE::NAME =:= $new; CORE::{"&NAME"} := $old; $seen';
law 'a built-in sub can be bound to another one and back, in every spelling', (@rebind X <none samecase>).map(*.List).List, -> $src, $n { EVAL("my \$old := \&CORE::$n; my sub mine \{ 7 \}; my \$new := \&mine; " ~ $src.subst('NAME', $n, :g)) };
law '$CORE::_ can be bound, and read back in every spelling', @ints.head(15).List, -> $v { EVAL("\$CORE::_ := $v; my \@a = \$CORE::_, CORE::<\$_>, \$::('CORE')::_; my \$c = 'CORE'; \$::(\$c)::_ := {$v + 1}; \@a.push: \$CORE::_; \@a.push: \$::(\$c)::_; \@a") eqv [$v, $v, $v, $v + 1, $v + 1] };

# ---- UNIT::, SETTING:: ----
my $of-the-unit = 'outermost';
law 'UNIT:: is the outermost scope of the file, or of the EVAL the code is in', @two, -> $x, $y { my $of-the-unit = 'inner'; my $unit = 'UNIT';
    ('file' => $UNIT::of-the-unit eq 'outermost' && $::($unit)::of-the-unit eq 'outermost' && UNIT::<$of-the-unit> eq 'outermost', 'EVAL' => EVAL("my \$of-the-unit = $x; \{ my \$of-the-unit = $y; (\$UNIT::of-the-unit, \$::(\$unit)::of-the-unit, UNIT::<\$of-the-unit>) \}") eqv ($x, $x, $x),
     'the caller\'s' => do { my $f = EVAL("my \$of-the-unit is dynamic = $x; -> \$fn \{ my \$of-the-unit is dynamic = $y; \$fn() \}"); ($f({ $CALLER::UNIT::of-the-unit }), $f({ $CALLER::($unit)::of-the-unit }), $f({ $UNIT::of-the-unit })) eqv ($x, $x, 'outermost') }) };
law 'SETTING:: is the scope around the unit: built-ins for a file, the code around it for an EVAL', (True, False).List, -> $b { my sub not($x) { $x }; my $s = 'SETTING'; my $f = EVAL('-> $fn { $fn() }');
    ('file' => &SETTING::not($b) === !$b && &::($s)::not.($b) === !$b, 'mine' => not($b) === $b, 'EVAL' => EVAL("\&SETTING::not($b)") === $b && EVAL("\&::(\$s)::not($b)") === $b, 'the caller\'s' => $f({ &CALLER::SETTING::not($b) }) === $b && $f({ &CALLER::($s)::not($b) }) === $b) };

# ---- CALLER::, DYNAMIC:: ----
law 'CALLER::CALLER:: is looked up at each call, from the one who calls', @two, -> $x, $y { my $get = sub { sub { $CALLER::CALLER::a } }; my $one = sub { my $a is dynamic = $x; $get() }; my $late = $one();
    my sub caller-of($v) { my $a is dynamic = $v; middle() }; my sub middle() { $late() }; ('gone' => !(try $late()).defined, 'afresh' => caller-of($x) === $x && caller-of($y) === $y) };
law 'is dynamic leaves a variable what it is for its own scope', @two, -> $x, $y { my $a is dynamic = $x; my $was = $a; $a = $y; my $now = $a; $a++; my @l is dynamic = $x, $y; @l.push: $x; $was === $x && $now === $y && $a === $y + 1 && @l eqv [$x, $y, $x] };
law 'binding $CALLER::x binds the x of the caller',    @two, -> $x, $y { my $other = $y; my sub rebind { $CALLER::foo := $other }; my $foo is dynamic = $x; my $was = $foo; rebind; my $now = $foo; $other++; $was === $x && $now === $y && $foo === $y + 1 && $foo =:= $other };
law 'DYNAMIC:: keeps x and $*x apart, and gives nothing for a name that is not there', @two, -> $x, $y { my $plain is dynamic = $x; my $*starred = $y; my $d = 'DYNAMIC';
    ('plain' => EVAL('$DYNAMIC::plain') === $x && DYNAMIC::<$plain> === $x && EVAL('$::($d)::plain') === $x, 'starred' => DYNAMIC::<$*starred> === $y && DYNAMIC::.<$*starred> === $y && ::($d)::('$*starred') === $y,
     'not across' => !DYNAMIC::<$starred>.defined && !DYNAMIC::<$*plain>.defined && !::($d)::('$*plain').defined, 'nowhere' => !DYNAMIC::<$*nowhere-at-all>.defined && !::($d)::('$*nowhere-at-all').defined) };
law 'DYNAMIC:: in a block looks at its callers and not at the scopes around it', @two, -> $x, $y { my $d = 'DYNAMIC'; my sub with-v(&f) { my $v is dynamic = $x; f() }; my (&f, &g) := do { my $v is dynamic = $y; ({ DYNAMIC::<$v> }, { $::($d)::v }) };
    ('callers' => with-v({ DYNAMIC::<$v> }) === $x && with-v({ $::($d)::v }) === $x, 'not outers' => !(try f()).defined && !(try g()).defined) };
law 'DYNAMIC:: with the twigil goes on to GLOBAL:: and PROCESS::, without it not', @ints.head(10).List, -> $v { $GLOBAL::laws-of-global = $v; my $d = 'DYNAMIC';
    ('GLOBAL' => (DYNAMIC::<$*laws-of-global> // 0) === $v, '::()' => (::($d)::('$*laws-of-global') // 0) === $v, 'PROCESS' => DYNAMIC::<$*IN> === $PROCESS::IN && (::($d)::('$*OUT') // 0) === $PROCESS::OUT, 'without' => !DYNAMIC::<$laws-of-global>.defined && !::($d)::('$laws-of-global').defined) };
law 'a $* parameter is a dynamic variable for what the sub calls: the value, a copy or the variable itself', @two, -> $x, $y { my sub see($new) { my $was = $*a; $*a = $new if $new.defined; $was }; my sub plain($*a) { see(Nil) }; my sub copy($*a is copy) { my $was = see($y); ($was, $*a) }; my sub rw($*a is rw) { my $was = see($y); ($was, $*a) };
    my ($c, $r) = $x, $x; ('plain' => plain($x) === $x, 'is copy' => copy($c) eqv ($x, $y) && $c === $x, 'is rw' => rw($r) eqv ($x, $y) && $r === $y) };

# ---- chains ----
my @packs = <DYNAMIC:: OUTER:: CALLER:: UNIT:: MY:: CORE:: LEXICAL:: OUTERS:: CALLERS:: SETTING:: OUR::>;
law 'any chain of pseudo-packages is valid, and a name that is not there is undefined at its end', ('DYNAMIC::', |@packs.map({ $_ x 100 }), 'CORE::CALLERS::CORE::', 'CORE::UNIT::', |(^25).map({ (^(1 + rnd(30))).map({ one-of(@packs) }).join })).List, -> $chain { !EVAL('$' ~ $chain ~ 'True').defined };

# ---- pragmas ----
law 'use dynamic-scope makes every declaration dynamic, or those it lists, up to the end of its block', ('V', |@words.head(15)).List, -> $w { my $v = "v$w"; my @in = 'my $V; $V.VAR.dynamic', 'my ($o, $V); $V.VAR.dynamic && $o.VAR.dynamic', 'my @V; @V.VAR.dynamic', 'my Int $V = 3; $V.VAR.dynamic';
    my sub run($prag, $src) { EVAL("\{ $prag; {$src.subst(/(<[$@]>) V »/, { $0 ~ $v }, :g)} \}") };
    ('all' => so @in.map({ run('use dynamic-scope', $_) }).all, 'listed' => EVAL("use dynamic-scope <\$$v \$g>; my \$$v; my \$f; my (\$g, \$h); (\${$v}.VAR.dynamic, \$f.VAR.dynamic, \$g.VAR.dynamic, \$h.VAR.dynamic)") eqv (True, False, True, False),
     'outside' => EVAL("my \$a; \{ use dynamic-scope; my \$b \}; my \${$v}; (\$a.VAR.dynamic, \${$v}.VAR.dynamic)") eqv (False, False)) };
law 'temp and let on an element of a hash that no strict made', (|(('a', (42, 8)), ('a', (42, 9))), |pairs-of(@words, @two, :n(20))).List, -> $k, $xy { my ($x, $y) = $xy.list;
    EVAL("my \@r; no strict; \%h\<$k> = $x; \{ temp \%h\<bb> = $y; temp \%h\<$k> = $y; \@r.push: \%h\<bb>, \%h\<$k> \}; \@r.push: \%h\<$k>, \%h\<bb>.defined; \{ let \%h\<cc> = $y; True \}; \@r.push: \%h\<cc>, \%h\<dd>\<ee>.defined, \%h\<nn>; \@r") eqv [$y, $y, $x, False, $y, False, Any] };

# ---- names ----
law '$! is found by name too',                         @words.head(10).List, -> $w { try { die $w }; my $e = $::('!'); $e.defined && $e.message eq $w };
law 'and so is a dynamic variable of the process',     <%*ENV $*PID @*ARGS $*OUT>, -> $n { (::($n)).defined && ::($n) === EVAL($n) };
law 'a name that is empty cannot be looked up',        ('::().Str', '::("").Str', '$::("").Str').List, -> $src { throws-a({ EVAL $src }) };
law 'a name may begin with the letters of an operator',  (<or and x xx eq div mod lt cmp min xor not so Z X ne gcd> X <der dante yz -beer _1 ual>).map({ .[0] ~ .[1] }).grep({ $_ ne any(<orual not-beer>) }).map({ $_ }).List.rotor(20, :partial).map(*.List.item).List, -> $names {
    EVAL('(' ~ $names.map({ "do \{ sub $_\(\$what) \{ '$_ ' ~ \$what \}; sub {$_}q \{ 'none' \}; {$_}('a') eq '$_ a' && ($_ 'b') eq '$_ b' && ({$_}q) eq 'none' \}" }).join(",\n") ~ ')').all.so };
# The name in <...>, with «...» when there is a < or > in it, and back to <...> with backslashes when «...» would not do either.
sub op-name($op) { $op !~~ /<[<>]>/ ?? "infix:<$op>" !! $op !~~ /<[«»$]>/ ?? "infix:«$op»" !! "infix:<{$op.subst(/<[<>]>/, { "\\$_" }, :g)}>" }
law 'the name of a built-in operator is its category and its symbol in <>, or in «» if there is a < or > in it', ('==', '=>', '>=', '<=', '<=>', '+', '-', '~~', 'eq', 'min', '<', '>', '+<', '+>', '~<', '?^', '...', '..', '^..^', 'xx', '=:=', '//').List, -> $op { str-is(EVAL("\&[$op].name"), op-name($op)) };
my @own = '~~>', '~~>»', '$>', '$<', '<~', '~!~', '»~', '<=!=>', '!<>!', '<$>';
my @own-quoted = @own.map(*.subst(/<[<>]>/, { "\\$_" }, :g));
my @own-names = |((try EVAL(@own-quoted.map({ "my sub infix:<$_> \{ \"\$^a \$^b\" \}; " }).join ~ '(' ~ @own-quoted.map({ "\&infix:<$_>.name, " }).join ~ ')')) // ());      # in one EVAL: a new operator is expensive
law 'the same for an operator of one\'s own, with a backslash before < and > where «» would not do', @own.keys.List, -> $i { str-is(@own-names[$i], op-name(@own[$i])) };
law '.VAR.name, .?name, .+name and .*name are the name of the variable', @words, -> $w { my $n = "v$w"; my @got = EVAL("my \${$n} = 1; my Int \@{$n} = 2; my \%{$n}; (\${$n}.VAR.name, \${$n}.VAR.?name, \${$n}.VAR.+name, \${$n}.VAR.*name, \@{$n}.VAR.name, \%{$n}.VAR.?name)"); @got eqv ["\$$n", "\$$n", ("\$$n",), ("\$$n",), "\@$n", "\%$n"] };

done-laws;
