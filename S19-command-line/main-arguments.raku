# Laws behind roast/S19-command-line/arguments.t, with what S06-other/main.t, main-usage.t and
# 6.c/S06-other/main-refactored.t say about how a list of arguments becomes a call of MAIN
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Runs a MAIN on a list of arguments, in this process: what it got, positional and named.
sub parse(@args, *%opts) {
    my %*SUB-MAIN-OPTS = %opts;
    my $got;
    my sub MAIN(*@p, *%n) { $got = (@p.List, %n.Map) }
    temp @*ARGS = @args;
    RUN-MAIN(&MAIN, Nil);
    $got
}
# Standard error that says nothing, and remembers.
class Quiet { has $.text = ''; method print(*@a) { $!text ~= @a.join; True }; method say(*@a) { $!text ~= @a.join ~ "\n"; True }; method print-nl { $!text ~= "\n"; True }; method flush { True }; method t { False } }

# A command line is options and then positionals. An option is (name, argument text, value).
my @names = flat 'a' .. 'e', <name long-name é verbose x1 no-x Help>;
my @texts = '42', '-5', '1.5', '1e3', '0x1f', '1/2', 'abc', 'a b', '', 'x=y', '--z', 'é日', '3+4i', "two\nlines", ' ', '/', '"q"', '0';
sub option { my $n = one-of(@names); my $dash = one-of(['-', '--']); my $t = one-of(@texts);
    given rnd(4) { when 0 { ($n, "$dash$n", True) }; when 1 { ($n, "$dash/$n", False) }; default { ($n, "$dash$n=$t", val($t)) } } }
sub plain-text { one-of(@texts.grep(!*.starts-with('-')).List) }
my @lines = (^250).map({ ((^rnd(6)).map({ option }).eager.List, (^rnd(5)).map({ plain-text }).eager.List) }).List;
# The named arguments a list of options stands for: an option given more than once has a list.
sub named($o) { my %h; %h{.[0]}.push(.[2]) for @$o; %h.map({ .key => (.value.elems == 1 ?? .value[0] !! .value.Array) }).Map }
sub values-of($p) { $p.map({ val($_) }).List }
sub agree($got, $p, %n) {
    my @wrong = %n.keys.sort.grep({ !($got[1]{$_} eqv %n{$_}) });
    ('positional' => alike($got[0].List, $p.List), 'names' => alike($got[1].keys.sort.List, %n.keys.sort.List), 'values' => alike($got[1]{@wrong}.List, %n{@wrong}.List)) }

law 'options before positionals are the named arguments, the rest the positional ones', @lines, -> $o, $p { agree(parse([|$o.map(*[1]), |$p]), values-of($p), named($o)) };
law 'after the first positional everything is positional', @lines, -> $o, $p { agree(parse(['first', |$o.map(*[1]), |$p]), ('first', |values-of($o.map(*[1])), |values-of($p)), {}) };
law '-- ends the options, and is not an argument itself', @lines, -> $o, $p { agree(parse([|$o.map(*[1]), '--', |$o.map(*[1]), |$p]), (|values-of($o.map(*[1])), |values-of($p)), named($o)) };
law 'a second -- is an argument',                  @lines.head(40), -> $o, $p { agree(parse(['--', '--', |$p]), ('--', |values-of($p)), {}) };
law 'with :named-anywhere options may stand after and between positionals', pairs-of(@lines, (0 .. 20), :n(200)), -> $l, $k { my ($o, $p) = $l.list; my @all = $p.list; my $at = 0;
    for $o.list { $at = ($at + $k) mod (@all + 1); @all.splice($at, 0, .[1]) }
    my @order = @all.grep({ $_ ~~ any($o.map(*[1])) }); my $sorted = @order.map(-> $t { $o.first(*[1] eq $t) }).List;
    agree(parse(@all, :named-anywhere), values-of($p), named($sorted)) };
law 'with :named-anywhere -- still ends the options', @lines.head(80), -> $o, $p { agree(parse([|$p, |$o.map(*[1]), '--', |$o.map(*[1])], :named-anywhere), (|values-of($p), |values-of($o.map(*[1]))), named($o)) };
law 'one dash and two dashes are the same',        pairs-of(@names, @texts, :n(60)), -> $n, $t { alike(parse(["-$n=$t"])[1]{$n}, parse(["--$n=$t"])[1]{$n}) && same(parse(["-$n"])[1]{$n}, parse(["--$n"])[1]{$n}) };
law 'a value is everything after the first =',     pairs-of(@names, @texts, :n(60)), -> $n, $t { same-str(parse(["--$n=$t"])[1]{$n}, $t) && same-str(parse(["--$n=a=$t"])[1]{$n}, "a=$t") };
law 'an argument that looks like a number is that number and that string', ints(:n(60)).grep(* >= 0).List, -> $i { my $v = parse([~$i, "--n=5"])[0][0]; $v ~~ IntStr && equal(+$v, $i) && same-str(~$v, ~$i) };
law 'the name of a Bool or an Order is that value', (True, False, Less, Same, More), -> $v { same(parse([$v.key])[0][0], $v) && same(parse(["--n={$v.key}"])[1]<n>, $v) };
law 'with :bundling -abc is -a -b -c, and --abc is one name', lists-of(('a' .. 'h').list, :n(40), :max(5)).map(*.unique.List.item).grep(*.elems > 1).List, -> $l {
    alike(parse(['-' ~ $l.join], :bundling)[1].pairs.sort.List, $l.sort.map({ $_ => True }).List) && alike(parse(['--' ~ $l.join], :bundling)[1].pairs.List, ($l.join => True,)) };
law 'without it -abc is one name',                 @names.head(8), -> $n { alike(parse(["-{$n}xy"])[1].pairs.List, ("{$n}xy" => True,)) };

# The signature of MAIN.
law 'a typed MAIN gets its arguments',             triples-of((-50 .. 50), (True, False), <abc x=y é>, :n(60)), -> $n, $v, $s { my $got;
    my sub MAIN(Int $i, Bool :$v, Str :$s) { $got = (+$i, $v, ~$s) }
    temp @*ARGS = ($v ?? '--v' !! '--/v'), "--s=$s", '--', ~$n; RUN-MAIN(&MAIN, Nil); alike($got, ($n, $v, $s)) };
law 'a Str option may have its value in the next argument', ('abc', '42', 'é'), -> $s { my $got; my $*ERR = Quiet.new; my &*EXIT = { die 'no MAIN fits' }; my sub MAIN(Str :$s, *@r) { $got = (~$s, @r.elems) }
    temp @*ARGS = '--s', $s, 'more'; RUN-MAIN(&MAIN, Nil); alike($got, ($s, 1)) };
law 'an array option collects one or many',        (1 .. 5).list, -> $n { my $got; my $*ERR = Quiet.new; my &*EXIT = { die 'no MAIN fits' }; my sub MAIN(:@x) { $got = @x.map(*.Str).List }
    temp @*ARGS = (^$n).map({ "--x=v$_" }); RUN-MAIN(&MAIN, Nil); alike($got, (^$n).map({ "v$_" }).List) };

# When MAIN cannot be called.
law 'if no MAIN fits, the usage gets the same arguments and the program exits with 2, or 0 for --help', @lines.head(80), -> $o, $p { my ($exit, $got, $called); my $q = Quiet.new;
    { my $*ERR = $q; my $*OUT = $q; my &*EXIT = { $exit = $_ }; my sub MAIN('never matches this') { $called = True }
      my sub GENERATE-USAGE(&m, *@p, *%n) { $got = (@p.List, %n.Map); 'the usage' }
      temp @*ARGS = (|$o.map(*[1]), |$p); RUN-MAIN(&MAIN, Nil) }
    ('not called' => !$called, 'exit' => equal($exit, 2), 'usage' => $q.text.contains('the usage'), |agree($got, values-of($p), named($o))) };
law 'with --help it exits with 0',                 @lines.head(30), -> $o, $p { my ($exit, $called); my $q = Quiet.new;
    { my $*ERR = $q; my $*OUT = $q; my &*EXIT = { $exit = $_ }; my sub MAIN('never matches this') { $called = True }; temp @*ARGS = ('--help', |$p); RUN-MAIN(&MAIN, Nil) }
    equal($exit, 0) && !$called };
law 'the usage names every parameter of MAIN',     lists-of(<alpha beta gamma delta>, :n(8), :max(3)).map(*.unique.List.item).List, -> $l { my $q = Quiet.new; my $exit;
    { my $*ERR = $q; my $*OUT = $q; my &*EXIT = { $exit = $_ }; my sub MAIN($alpha, $beta, Bool :$gamma, Str :$delta) { }; temp @*ARGS = (); RUN-MAIN(&MAIN, Nil) }
    so $l.map({ $q.text.contains($_) }).all };
law 'a sub ARGS-TO-CAPTURE of one\'s own decides instead', @lines.head(60), -> $o, $p { my ($seen, $got);
    my sub MAIN(*@p, *%n) { $got = (@p.List, %n.Map) }
    my sub ARGS-TO-CAPTURE(&main, @args) { $seen = @args.List; Capture.new(list => @args.reverse.List, hash => Map.new('n' => @args.elems)) }
    my @a = (|$o.map(*[1]), |$p); temp @*ARGS = @a; RUN-MAIN(&MAIN, Nil);
    ('sees them' => alike($seen, @a.List), 'positional' => alike($got[0].List, @a.reverse.List), 'named' => alike($got[1]<n>, @a.elems)) };

table 'argument', ('--a', '-a', ':a', ':a=1', ':/a', '--/a', '--/a=5', '-/a=5', '--a=', '-a=', '--a b=3', '--=5', '-', '---a', '--a=1=2', '-5', '-5a', '-n5', '--5', '-.5', '--a=True', '--a=No', '', ' ', '-a-b', '--a/b', '/a', '--/', '--/=3', '+5', '１', '--a=-1', '--é=1'),
    -> $a { my $g = parse([$a, 'p']); $g[0].raku ~ ' ' ~ $g[1].pairs.sort.map({ "{.key.raku} => {.value.raku}/{?.value}" }).join(', ') };

done-laws;
