# Laws behind roast/S04-statements/given.t, when.t, if.t, unless.t, do.t and no-implicit-block.t:
# junctions as the topic or the condition, what a block after if, elsif or else is called with, conditions that are code,
# and the value of a statement that runs no branch.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = small-ints(:max(9));

# ---- junctions ----

# A junction matches when the right number of its values match, each by itself.
my %kinds; %kinds<any> = -> $n, $of { $n > 0 }; %kinds<all> = -> $n, $of { $n == $of }; %kinds<one> = -> $n, $of { $n == 1 }; %kinds<none> = -> $n, $of { $n == 0 };
my @items = (1, 2, 3, 7, 8, 13, 'a', 'b', '3', 'a1b', '123', <1>, <42>, 2.5).List;
my &in-range = { $_ ~~ Numeric ?? 1 <= $_ <= 7 !! $_ eq '3' }; my &digits = { !.Str.comb.grep({ !('0' le $_ le '9') }) }; my &three = { .Str eq '3' };
my @conditions = (('a type', Int, { $_ ~~ Int }), ('another type', Str, { $_ ~~ Str }), ('a value', 3, &three), ('a string', 'a', { $_ eq 'a' }), ('a range', 1 .. 7, &in-range), ('a regex', /^ \d+ $/, &digits)).map(*.List.item).List;
my @written = (('Int', { $_ ~~ Int }), ('Str', { $_ ~~ Str }), ('Int & Str', { $_ ~~ Int && $_ ~~ Str }), ('1..7', &in-range), ('/^ \d+ $/', &digits), ('3', &three)).map(*.List.item).List;
my @testers = @written.map({ EVAL 'sub (Mu \topic) { given topic { when ' ~ $_[0] ~ ' { True }; default { False } } }' });
my @lists = (^120).map({ (^(1 + rnd(4))).map({ one-of(@items) }).eager.List.item }).List;

law 'given any, all, one or none of some values, a when takes it as each value by itself decides', pairs-of(@lists, @conditions, :n(500)).grep({ $_[1][0] ne 'a value' || $_[0].all ~~ Numeric }).List, -> $l, $c { my \condition = $c[1]; my $n = $l.grep($c[2]).elems;
    %kinds.keys.sort.map(-> $kind { my \topic = $l.list."$kind"(); my $got; given topic { when condition { $got = True }; default { $got = False } }; "$kind, $c[0]" => $got === ?%kinds{$kind}($n, $l.elems) }).List };
law 'the same when the condition is written in the when', pairs-of(@lists, (^@written).List, :n(300)), -> $l, $w { my $n = $l.grep(@written[$w][1]).elems;
    %kinds.keys.sort.map(-> $kind { "$kind, @written[$w][0]" => @testers[$w]($l.list."$kind"()) === ?%kinds{$kind}($n, $l.elems) }).List };
law 'a string that looks like the number in the condition matches it, in a junction as it does alone', (any => ('3', 5), any => (4, 7, '3'), all => ('3', '3'), all => (3, '3'), one => (3, '3'), one => ('3', 4), none => (5, '3'), none => ('5', '6')).List, -> $p { my $three = 3; my \topic = $p.value."{$p.key}"();
    my $alone = $p.value.grep(-> $v { my $got = False; given $v { when $three { $got = True } }; $got }).elems; my $got = False; given topic { when $three { $got = True } }; equal($alone, $p.value.grep(*.Str eq '3').elems) && $got === ?%kinds{$p.key}($alone, $p.value.elems) };
law 'a plain topic against a condition that asks for two types at once', @items, -> $v { @testers[2]($v) === ($v ~~ IntStr) };
law 'when with a junction as the condition', pairs-of(@ints, int-lists(:n(40)).grep(*.elems).List), -> $x, $l { my $n = $l.grep(* == $x).elems;
    %kinds.keys.sort.map(-> $kind { my $j := $l.list."$kind"(); my $got = False; given $x { when $j { $got = True } }; $kind => $got === ?%kinds{$kind}($n, $l.elems) }).List };

# ---- what the block after a condition is called with ----

# The same items; `but` makes values that only === can be asked about.
sub alike-each($a, $b) { $a.elems == $b.elems && so($a.keys.map({ $a[$_] === $b[$_] || $a[$_] eqv $b[$_] }).all) || !$a.elems && !$b.elems }

my @values := (42, (42, 42), (1, (2, (3, $(4, 5)))), ((1, 2), (3, 4)), (1, 2), 'text', ($(1, 2),), (7,)).List;
my @false := (0, '', (), 3 but False, Any).List;
# A slurpy of each kind, and what it holds of one value: all of it flat, the value as it is, or its items.
my @slurpies = (('', '@_', { [.flat] }), ('-> *@a', '@a', { [.flat] }), ('-> :$foo, *@a', '@a', { [.flat] }), ('-> *%, *@a', '@a', { [.flat] }), ('-> **@a', '@a', { [$_<>,] }), ('-> +@a', '@a', { [.list] })).map(*.List.item).List;
my @shapes = (('if v %s { $got = %s }', @values), ('if 0 { } elsif v %s { $got = %s }', @values), ('if 0 { } elsif "" { } elsif v %s { $got = %s } else { }', @values),
    ('if v { } else %s { $got = %s }', @false), ('if 1 == 2 { } elsif v { } else %s { $got = %s }', @false)).map(*.List.item).List;
law 'a block with a slurpy parameter after if, elsif or else gets the last condition tested', (@shapes X @slurpies).map(*.List.item).List, -> $t { my ($shape, $slurpy) = $t.list;
    my &run = EVAL 'my $f = -> \v { my $got = "not run"; ' ~ sprintf($shape[0], $slurpy[0], $slurpy[1] ~ '.Array') ~ '; $got }; $f';
    my @bad; for $shape[1].list -> \v { my $want = do given v { $slurpy[2]($_) }; my $got = run(v); @bad.push: v.raku ~ ' gave ' ~ $got.raku unless alike-each($got, $want) }
    !@bad || Mismatch.new(got => @bad, want => 'the value as that slurpy takes one argument') };
law 'the condition chosen is the one the block gets: the first true one, or the last false one', triples-of((0, '', 4, 'a'), (0, '', 5, 'b'), (1, 2)), -> $a, $b, $unused { my $got;
    if $a -> *@a { $got = ('if', @a[0]) } elsif $b -> *@b { $got = ('elsif', @b[0]) } else -> *@c { $got = ('else', @c[0]) }
    alike($got.List, $a ?? ('if', $a) !! $b ?? ('elsif', $b) !! ('else', $b)) };

# A my in the head of a statement belongs to the block around it.
law 'a my in the head of if, unless, given, while, for or loop is seen in the body and after it', @ints.grep(* > 0).List, -> $v { my %y; my %x;
    { if (my $x = $v) == $v { %y<if> = $x + 3 }; %x<if> = $x }
    { unless (my $x = $v) != $v { %y<unless> = $x + 3 }; %x<unless> = $x }
    { given my $x = $v { when $v { %y<given> = $x + 3 } }; %x<given> = $x }
    { while my $x = $v { %y<while> = $x + 3; last }; %x<while> = $x }
    { for my @a = $v, $v + 1, 3 { %y<for> = @a[0] + 3; last }; %x<for> = @a[0]; %y<all> = @a.elems }
    { loop (my $x = $v; $x < 100; $x++) { %y<loop> = $x + 3; last }; %x<loop> = $x }
    (|<if unless given while for loop>.map({ |("$_ body" => equal(%y{$_}, $v + 3), "$_ after" => equal(%x{$_}, $v)) }), 'the whole list' => equal(%y<all>, 3)).List };

# ---- no branch ----

my @none = 'if 0 { 1 }', 'if 0 { 1 } elsif 0 { 2 }', 'if $f { 1 } elsif $f { 2 }', 'unless 1 { 1 }', 'unless !$f { 1 }', 'with Any { 1 }', 'without 1 { 1 }', 'if 0 { 1 } orwith Nil { 2 }';
law 'a statement that runs no branch is Empty: undefined in a scalar, nothing in a list', @none, -> $s { my $got = EVAL "my \$f = 0; my \$x = do $s; my \$l = (42, do $s, 43); my \@a = (44, ($s), 45); my \\e = ($s); [\$x.defined, \$l, \@a, e ~~ Slip, e.elems, e =:= Empty]";
    ('scalar' => $got[0] === False, 'list' => alike($got[1].List, (42, 43)), 'array' => alike($got[2], [44, 45]), 'a Slip of nothing' => $got[3] && $got[4] == 0, 'Empty itself' => $got[5]) };
law 'do with a statement, and with a block holding it, give its value', @ints, -> $x { my $s = do given $x { when 3 { 'three' }; when * < 0 { 'below' }; default { $_ * 2 } }; my $b = do { given $x { when 3 { 'three' }; when * < 0 { 'below' }; default { $_ * 2 } } };
    my $want = $x == 3 ?? 'three' !! $x < 0 ?? 'below' !! $x * 2; same($s, $want) && same($b, $want) };
law 'do takes the whole expression after it: an operator before it waits', pairs-of(@ints, @ints), -> $a, $b { ('*' => equal((2 * do $a + $b), 2 * ($a + $b)), '-' => equal(($a - do $b + 1), $a - ($b + 1)), 'do do' => equal((do do $a + $b), $a + $b)) };

# ---- conditions that are code, and the topic ----

law 'when .method, when { block }, when -> $t { }, and when &sub are called with the topic and tested for truth', @ints, -> $x { my @got; my sub yes { True }; my sub no { False }; my sub third($v) { $v %% 3 };
    given $x { when .so { @got.push: 'so' }; default { @got.push: 'not so' } }
    given $x { when { $_ == 4 } { @got.push: 4 }; when { $_ < 4 } { @got.push: 'less' }; default { @got.push: 'more' } }
    given $x { when -> $t { $t == 4 } { @got.push: 4 }; when -> $t { $t < 4 } { @got.push: 'less' }; default { @got.push: 'more' } }
    given $x { when &no { @got.push: 'no' }; when &yes { @got.push: 'yes' } }
    given $x { when &third { @got.push: 'third' }; default { @got.push: 'not third' } }
    given $x { when .isa(Str) { @got.push: 'Str' }; when .isa(Int) { @got.push: 'Int' } }
    my $side = $x == 4 ?? 4 !! $x < 4 ?? 'less' !! 'more'; alike(@got, [($x ?? 'so' !! 'not so'), $side, $side, 'yes', ($x %% 3 ?? 'third' !! 'not third'), 'Int']) };
law 'when with code of two parameters is an error', @ints, -> $x { my $ran = False; throws-a({ given $x { when -> $t, $r { True } { $ran = True } } }) && !$ran };
class Box { has %.things is rw; has $.name is rw = 'box'; method twice { $!name x 2 } }
law 'given makes the topic usable by .method, .attribute, .<key>, .{key} and .[index]', words-domain(:n(40)), -> $w { my %h; my $b = Box.new; my ($long, $short, $sub);
    given $b { $long = $_.twice; $short = .twice; $_.things<a> = $w; .things<b> = $w; .name = $w; $sub = .twice }
    given %h { .{"k$w"} = 1; .<key> = $w; .{'other'} = .<key> }
    my @l = do given [$w, 2] { .[1], .[0] };
    ('method' => same-str($long, 'boxbox') && same-str($short, 'boxbox'), 'attribute' => alike($b.things, %(a => $w, b => $w)) && same-str($sub, $w x 2), 'hash' => alike(%h, %("k$w" => 1, key => $w, other => $w)), 'array' => alike(@l, [2, $w])) };
law 'when with a regex sets $/ and $0 for its block', words-domain(:n(80)), -> $w { my ($whole, $first, $last, $inner) = '' xx 4; my $in = "<$w>";
    given $in { when /'<' (.) (.*) '>'/ { $whole = ~$/; $first = ~$0; $last = ~$1 } }
    given $w { when $w { when /^ (.)/ { $inner = ~$0 } } }
    ('$/' => same-str($whole, $in), '$0' => same-str($first, $w.substr(0, 1)), '$1' => same-str($last, $w.substr(1)), 'in an inner when' => same-str($inner, $w.substr(0, 1))) };
law 'a when inside a when picks among its own, and its default is the inner one', (0 .. 9).list, -> $x { my $first = False; given $x { when Int { when $x { $first = True } } }
    my sub nest($_) { when 2 .. 9 { when 2 { 'two' }; when 4 { 'four' }; default { 'huge' } }; default { 'little' } }
    same-str(nest($x), $x < 2 ?? 'little' !! $x == 2 ?? 'two' !! $x == 4 ?? 'four' !! 'huge') && $first };
law 'succeed and proceed in a for end or leave the when, and the loop goes on', lists-of((0, 1, 2, 3), :n(100)), -> $l { my ($zero, $one, $two, $past) = 0 xx 4; my @rest;
    for $l.list { when 0 { $zero++; proceed }; when 1 { $one++; succeed; $past++ }; when 2 { $two++ }; default { @rest.push: $_ }; $past++ }
    ('0' => equal($zero, $l.grep(0).elems), '1' => equal($one, $l.grep(1).elems), '2' => equal($two, $l.grep(2).elems), 'default, also after proceed' => alike(@rest, [$l.grep({ $_ == 0 || $_ == 3 })]), 'nothing past them' => equal($past, 0)) };

done-laws;
