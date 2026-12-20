# Laws at the very points of roast/S32-scalar: defined.t, undef.t and perl.t. The values, the variables and the steps are those of the tests.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- defined, as a sub and as a method ----

# Each is written down as a program too, so that the literal itself is asked.
my @asked = ('Mu', False), ('Int', False), ('Num', False), ('Str', False), ('Any', False), ('1', True), ('""', True), ('"a"', True), ('0', True), ('()', True), ('[]', True), ('{}', True), ('7', True), ("'b'", True), ('"hi"', True), ('Bool::False', True);
law 'defined of the literals of defined.t: a Bool, and the right one', @asked, -> $code, $want {
    ('sub' => EVAL("defined($code)") === $want, 'method' => EVAL("($code).defined") === $want, 'a Bool' => EVAL("defined($code)").WHAT === Bool && EVAL("($code).defined").WHAT === Bool,
     'in a variable' => EVAL("my Mu \$x = $code; (defined(\$x), \$x.defined).join(q[ ])") eq "$want $want") };

my @steps = (Nil, False), (1, True), ('', True), (Nil, False), ('a', True), (Mu, False), ('b', True), (0, True), (7, True), (Any, False), ('hi', True);
law 'a variable takes the values of defined.t one after the other', [1], -> $ {
    my $plain; my Mu $typed; my $first = !defined($plain) && !$plain.defined && !defined($typed) && !$typed.defined; our $GLOBAL;
    my @bad; for @steps -> $s { my ($v, $want) = |$s; $plain = $v; $typed = $v;
        @bad.push: $v.raku unless (defined($plain), $plain.defined, defined($typed), $typed.defined) eqv ($want, $want, $want, $want) }
    undefine($plain); undefine($typed);
    ('never assigned' => $first, 'each step' => equal(+@bad, 0), 'undefine' => !defined($plain) && !$typed.defined, 'an our variable' => defined($GLOBAL) === False) };
law 'an undefined variable takes a defined value by +=, and an undefined one by =', [1], -> $ {
    my $a; my $b; our $NEVER; my $warned = 0; { $a += 1; CONTROL { when CX::Warn { $warned++; .resume } } }; my $one = $a;
    undefine $a; my $gone = defined($a); $a = 'hi'; my $hi = defined($a); $a = $b; my $lexical = defined($a); $a = 'hi'; $a = $NEVER; my $package = defined($a);
    ('+=' => same($one, 1), 'no warning' => equal($warned, 0), 'undefine' => !$gone, 'a string' => $hi, 'an undefined lexical' => !$lexical, 'an undefined package variable' => !$package) };
law 'undefine of a variable twice leaves it undefined', ('baz', 1, 0, '', [1, 2], (a => 1), Any), -> $v {
    sub foo { my $a = $v; undefine $a; undefine $a; $a }
    !defined(foo()) };
law 'arrays and hashes are defined: never assigned, assigned, after Nil, after undefine', [1], -> $ {
    my @bax; my %h; my @was = defined(@bax), @bax.defined, defined(%h), %h.defined; @bax = 3, 4, 5; %h = bar => 'baz', quux => 'quuz'; @was.push: defined(@bax), defined(%h); @bax = Nil; %h = (); @was.push: defined(@bax), defined(%h);
    undefine(@bax); undefine(%h); @was.push: defined(@bax), defined(%h); my $empty = !@bax && !%h; @bax = (1); %h = (1, 1); @was.push: defined(@bax), defined(%h);
    ('always' => so(@was.map({ $_ === True }).all), 'emptied' => $empty, 'again' => @bax eqv [1] && equal(%h.elems, 1)) };
law 'defined is a list operator, and can be taken as a value', [1], -> $ {
    my $pair = (defined('a' => 5) ~~ Bool); my %a = (a => 1);
    ('a pair' => $pair === True, 'the sub' => defined(&defined) && &defined ~~ Callable && &defined(1) === True && &defined(Int) === False,
     'a key' => defined(%a{"a"}) === True, 'no key' => defined(%a{"b"}) === False && defined %a{"a"}) };

# ---- elements ----

law 'one element taken out, and then there is none', <pop shift>, -> $take {
    my @ary = 'arg1'; my $a = @ary."$take"(); my $got = $a; $a = quietly @ary."$take"(); my $s = do { my @b = 'arg1'; my $x = $take eq 'pop' ?? pop(@b) !! shift(@b); my $y = quietly $take eq 'pop' ?? pop(@b) !! shift(@b); ($x, defined($y)) };
    ('the first' => same($got, 'arg1'), 'the second' => !defined($a), 'sub' => $s eqv ('arg1', False)) };
law 'a key that is there, one that is not, one undefined and one deleted', [1], -> $ {
    my %hash = (bar => 'baz', quux => 'quuz'); my $there = defined(%hash<bar>) && !defined(%hash<bargho>); undefine %hash<bar>; my $undefined = !defined(%hash<bar>) && (%hash<bar>:exists) && same(%hash<quux>, 'quuz');
    %hash<bar> = 'baz'; my $gone = %hash<bar>:delete;
    ('there' => $there, 'undefine' => $undefined, 'the deleted value' => same($gone, 'baz'), 'after' => !defined(%hash<bar>) && !(%hash<bar>:exists) && defined(%hash<quux>)) };
law 'my Array $a, my Hash $h, my Dog $spot: undefined, and what is in them too, until they are filled', [1], -> $ {
    my class Dog { }; my Array $an; my Hash $h; my Dog $spot; my @before = defined($an), defined($an[0]), defined($an), defined($h), defined($h<blergh>), defined($h<blergh>), defined($h), defined($spot);
    $an.push('blergh'); my $popped = $an.pop; my $more = quietly $an.pop; $h<blergh> = 1; my $once = $h<blergh>:delete; my $twice = $h<blergh>:delete; $spot .= new;
    ('before' => so(@before.map({ $_ === False }).all), 'push and pop' => same($popped, 'blergh') && !defined($more), 'delete' => same($once, 1) && !defined($twice), 'a Dog' => defined($spot) && $spot ~~ Dog) };
law 'undefine of an array or a hash is seen through the variable that holds it too', [1], -> $ {
    my @ary = <a b c d e>; my $r = @ary; my %hash = (1, 2, 3, 4); my $h = %hash; my $before = $r ~~ Array && defined($r) && +$r == 5 && $h ~~ Hash && defined($h) && +$h.keys == 2; undefine @ary; undefine %hash;
    ('before' => $before, 'array' => !+$r && +$r == 0 && defined($r) && $r ~~ Array, 'hash' => defined($h) && +$h.keys == 0 && $h ~~ Hash) };

# ---- * on the left of a list assignment ----

law 'a * skips one value of a list, also of one that a sub gives', [1], -> $ {
    my sub two { (1, 2) }; my ($a, $b, $c, $d, $e); (*, *, $a) = (1, 2, 3); (*, $b, *) = (1, 2, 3); ($c, *, *) = (1, 2, 3); (*, $d) = two(); ($e, *) = two();
    ($a, $b, $c, $d, $e) eqv (3, 2, 1, 2, 1) };

# ---- parameters ----

law 'parameters not passed are undefined, and the passed one is not', (('BAR',), ('BAR', 'BAZ')), -> @args {
    my sub bar ($bar, $baz?, :$quux) { ($bar, defined($baz), defined($quux), $bar.defined) }
    bar(|@args) eqv ('BAR', @args == 2, False, True) && bar(|@args, :quux(0)) eqv ('BAR', @args == 2, True, True) };

# ---- arithmetic with nothing ----

my $any; my @sums = ({ (Any) + 1 }, 1), ({ 1 + (Any) }, 1), ({ (Any) * 2 }, 0), ({ 2 * (Any) }, 0), ({ (Any) * (Any) }, 0), ({ $any + 1 }, 1), ({ 1 + $any }, 1), ({ $any * 2 }, 0), ({ $any * $any }, 0), ({ (Any) + (Any) }, 0);
law 'Any counts as 0 in a sum and in a product', @sums, -> &code, $want { same((quietly code()), $want) };
law 'Any repeated is a list of Anys', (0 .. 4).List, -> $n { alike([(Any) xx $n], [Any, Any, Any, Any].head($n).Array) };
law 'what EVAL of the empty string gives can be used further on', <uc lc chars flip>, -> $m { my $died = False; my $got; { $got = quietly EVAL("\&{$m}(EVAL(''))"); CATCH { default { $died = True } } }; !$died && $got ~~ Cool };

# ---- undefine of what is no variable ----

law 'undefine of a sub dies, and the sub is still there; also of the value it gives', [1], -> $ {
    my sub a_sub { 'møøse' }; my sub lie { Bool::False }; my sub def is rw { my $x = [] };
    my $first = throws-a({ undefine &a_sub }); my $value = throws-a({ undefine lie }); my $container = { undefine def; True }(); my $second = throws-a({ undefine &def });
    ('dies' => $first && $second, 'a value' => $value, 'a container lives' => $container, 'the subs' => defined(&a_sub) && defined(&def) && defined(&lie), 'can be called' => same(a_sub(), 'møøse') && lie() === False && def() ~~ Array) };
law 'a sub that is declared is defined, and a name that is not does not compile', [1], -> $ { my sub a_sub { 1 };
    ('declared' => EVAL('defined(&a_sub)') === True, 'not declared' => throws-a({ EVAL('!defined(&a_subwoofer)') }, X::Undeclared::Symbols), 'by its name' => !defined(try ::('&a_subwoofer')) && defined(::('&a_sub'))) };
law 'undefine gives the variable, to be assigned in the same statement', (('foo', 'bar'), (1, 2), ('foo', Int)), -> $old, $new { my $a = $old; undefine($a) = $new; $a === $new };
law 'temp and undefine together, in either order', [1], -> $ {
    my $b = my $c = my $d is default(42) = 'foo'; my @inside;
    { undefine temp $b; temp undefine($c); temp undefine($d) = 'baz'; @inside = $b, $c, $d }
    ('inside' => @inside[0] === Any && @inside[1] === Any && same(@inside[2], 'baz'), 'temp first' => same($b, 'foo'), 'undefine first' => $c === Any, 'the default' => same($d, 42)) };

# ---- a scalar written out and read back ----

my @plain = (1, '1'), (0, '0'), (-5, '-5'), ('a', '"a"'), (2/6, '<1/3>'), (1.5, '1.5'), (True, 'Bool::True'), (Int, 'Int');
law 'raku of a scalar is raku of its value, and any value can be stored in what it makes', @plain, -> $v, $text { my $a = $v; my $ra = EVAL($a.raku); my Int $i = 1; my $ri = EVAL($i.raku); my $of = $ra.VAR.of =:= Mu; $ra = 'another'; my $other = $ra; $ra = Nil;
    ('text' => same-str($a.raku, $text), 'back' => EVAL($a.raku) eqv $v, 'of' => $of, 'stored' => same($other, 'another') && $ra === Any, 'a typed one' => same($ri, 1)) };
law 'raku of a Rat makes the same Rat, and the same text again', (2/6, 1/3, -7/4, 10/5, 1/7, 0.0, 22/7), -> $r { my $t = $r.raku; my $back = EVAL($t); same($back, $r) && same-str($back.raku, $t) };

done-laws;
