# Laws behind roast/S02-names-vars/signature.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Signatures as text: some required positionals, some optional, maybe a slurpy, some named.
my @types = '', '', 'Int ', 'Str ', 'Any ';
my @sigs = (^150).map({
    my ($req, $opt, $slurpy, $named) = rnd(4), rnd(3), rnd(3) == 0, rnd(3);
    my @p = flat (^$req).map({ one-of(@types) ~ "\$r$_" }), (^$opt).map({ "\$o$_?" }), ($slurpy ?? '*@rest' !! Empty), (^$named).map({ ":\$n$_" });
    (@p.join(', '), $req, $opt, $slurpy, $named)
}).list;
my @lists = int-lists(:n(80)).grep(*.elems).list;

law ':(...) is a Signature',                          @sigs, -> $text, $req, $opt, $slurpy, $named { EVAL(":($text)").WHAT === Signature };
law 'arity is the required positionals; count the positionals, or Inf with a slurpy', @sigs, -> $text, $req, $opt, $slurpy, $named { my $s = EVAL(":($text)");
    equal($s.arity, $req) && equal($s.count, $slurpy ?? Inf !! $req + $opt) };
law 'params lists every parameter in order',          @sigs, -> $text, $req, $opt, $slurpy, $named { my @p = EVAL(":($text)").params;
    ('elems' => equal(+@p, $req + $opt + $slurpy + $named), 'named' => equal(+@p.grep(*.named), $named), 'slurpy' => equal(+@p.grep(*.slurpy), +$slurpy),
     'optional' => equal(+@p.grep({ .optional && .positional && !.slurpy }), $opt), 'names' => @p.map(*.name).join(' ') eq $text.comb(/ <[$@]> \w+ /).join(' ')) };
law 'the signature of a pointy block is eqv to the literal', @sigs, -> $text, $req, $opt, $slurpy, $named {
    ('pointy' => so($named) || alike(EVAL("-> $text \{ \}").signature, EVAL(":($text)")),
     'twice' => alike(EVAL(":($text)"), EVAL(":($text)"))) };
law 'signatures that differ are not eqv',             @sigs, -> $text, $req, $opt, $slurpy, $named {
    !(EVAL(":($text)") eqv EVAL(':(' ~ ('$extra', $text).grep(*.chars).join(', ') ~ ')')) };
law 'Signature.raku EVALs back to an eqv signature',  @sigs, -> $text, $req, $opt, $slurpy, $named { my $s = EVAL(":($text)"); alike($s.raku.EVAL, $s) };
law 'a signature stringifies to something',           @sigs, -> $text, $req, $opt, $slurpy, $named { my $s = EVAL(":($text)"); $s.gist ~~ Str && $s.raku.starts-with(':(') };
law 'a capture matches a signature exactly when a sub with it could be called so', pairs-of(@sigs, (0 .. 6).list, :n(200)), -> $sig, $k {
    my ($text, $req, $opt, $slurpy, $named) = $sig.list; my $untyped = $text.subst(/ [Int|Str|Any] ' ' /, '', :g);
    my $c = \(|(1 .. $k)); ?($c ~~ EVAL(":($untyped)")) == ($k >= $req && ($slurpy || $k <= $req + $opt)) };

# ---- binding ----
law 'my (...) := list binds each variable to its element', @lists, -> $l { my ($first, *@rest) := $l.List; $first === $l[0] && alike(@rest, [|$l[1 .. *]]) };
law 'binding gives the value itself, read-only',      ints(:n(40)), -> $x { my ($a) := \($x); $a === $x && !(try { $a++; 1 }).defined };
law 'an optional parameter without a value is undefined', ints(:n(40)), -> $x { my ($a, $b?) := ($x,); $a === $x && !$b.defined };
law 'array and slurpy parameters in a binding',       pairs-of(@lists, @lists, :n(100)), -> $p, $q { my ($x, @y, *@rest) := (42, $p.list, |$q);
    $x == 42 && alike(@y.List, $p.List) && alike(@rest, [|$q]) };
law 'named parameters bind from a hash',              @lists, -> $l { my (:@even, :@odd) := $l.classify({ $_ %% 2 ?? 'even' !! 'odd' });
    alike(@even.List, $l.grep(* %% 2).List) && alike(@odd.List, $l.grep(* % 2).List) };

table 'signatures', (':()', ':($a)', ':($a, $b?)', ':(*@a)', ':(:$n)', ':(:$n!)', ':(Int $a = 5)', ':($a is rw)', ':($a is copy)', ':(\\a)', ':($)', ':(@a, %h)', ':(&f)', ':(Int)', ':($a where * > 1)',
    ':(--> Int)', ':($a, *%h)', ':(|c)', ':(+a)', ':(**@a)', 'sub (:$n) { }.signature', 'sub ($a) { }.signature', '-> $a { }.signature', '{ $_ }.signature', '{ $^a + $^b }.signature',
    'sub (:$n) { }.signature eqv :(:$n)', '-> :$n { }.signature eqv :(:$n)', ':($a) eqv :($b)', ':(Int $a) eqv :($a)', ':($a).arity', ':($a?).arity', ':(*@a).count', 'method (:$n) { }.signature'),
    -> $s { EVAL($s) }, :format({ $_ ~~ Signature ?? .raku !! show($_) });

done-laws;
