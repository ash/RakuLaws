# Laws behind roast/S04-statements/{lazy,gather}.t: lazy { ... }, a block that runs when its value is wanted, and a gather
# that reads the array it is bound to. The blocks are text, as an implementation without lazy cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'lazy { ... } runs when its value is asked for the first time, and only then', (42, 0, 'a text', 2.5), -> $v { my $ran = 0; my ($before, $first, $between, $second) := EVAL('my $x := lazy { $ran++; $v }; my $b = $ran; my $f = $x + 0 if $v ~~ Numeric; $f = ~$x if $v ~~ Str; my $n = $ran; my $s = $v ~~ Str ?? ~$x !! $x + 0; ($b, $f, $n, $s)');
    ('not before' => $before === 0, 'the value' => $first eqv $v, 'then' => $between === 1, 'the value again' => $second eqv $v, 'not again' => $ran === 1) };
law 'a name bound to it cannot be assigned to, and the try does not run it', (42, 'a text'), -> $v { my $ran = 0; ('dies' => ?(throws-a { EVAL 'my $x := lazy { $ran++; $v }; $x = 23' }), 'not run' => $ran === 0) };
law 'a gather sees the values it has taken so far in the array that it is bound to', (1 .. 5).list, -> $n { my $seen = ''; my $all = EVAL 'my @a := gather { for 1 .. $n { take $_; $seen ~= ~@a[^$_] ~ ";" } }.list; @a.elems; @a.List'; ('the values' => alike($all, (1 .. $n).List), 'as seen' => same-str($seen, (1 .. $n).map({ (1 .. $_).join(' ') ~ ';' }).join)) };

done-laws;
