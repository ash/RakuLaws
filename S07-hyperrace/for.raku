# Laws behind roast/S07-hyperrace/for.t
# Not covered: that `hyper for` really uses another thread (allowed, not promised, for a given list)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(60), :max(20));

# A plain loop over a hyper or a race runs its body here, one element at a time.
law 'a plain for over a hyper is the loop over the list', @lists, -> $l { my $here = $*THREAD.id; my @seen; my $elsewhere = 0;
    for $l.hyper(:batch(2)).map(* + 1) { @seen.push: $_; $elsewhere++ if $*THREAD.id != $here }
    ('elements' => alike(@seen.List, $l.map(* + 1).List), 'thread' => equal($elsewhere, 0)) };
law 'a plain for over a race sees each element once, on this thread', @lists, -> $l { my $here = $*THREAD.id; my @seen; my $elsewhere = 0;
    for $l.race(:batch(2)).map(* + 1) { @seen.push: $_; $elsewhere++ if $*THREAD.id != $here }
    ('elements' => alike(@seen.sort.List, $l.map(* + 1).sort.List), 'thread' => equal($elsewhere, 0)) };
law 'the same with a postfix for', @lists, -> $l { my $here = $*THREAD.id; my @h; my @r; my $elsewhere = 0;
    (@h.push($_); $elsewhere++ if $*THREAD.id != $here) for $l.hyper(:batch(2));
    (@r.push($_); $elsewhere++ if $*THREAD.id != $here) for $l.race(:batch(2));
    ('hyper' => alike(@h.List, $l.List), 'race' => alike(@r.sort.List, $l.sort.List), 'thread' => equal($elsewhere, 0)) };

# The prefixes.
law '`hyper for` gives the values of its body in order', @lists, -> $l { my @v = do hyper for $l.list { $_ * 2 }; alike(@v.List, $l.map(* * 2).List) };
law '`race for` gives the values of its body in some order', @lists, -> $l { my @v = do race for $l.list { $_ * 2 }; alike(@v.sort.List, $l.map(* * 2).sort.List) };
law '`hyper for` and `race for` run the body once for each element', @lists, -> $l { my atomicint $n = 0; my atomicint $m = 0; my atomicint $sum = 0;
    hyper for $l.list { $n⚛++; $sum ⚛+= $_ }; race for $l.list { $m⚛++ };
    ('hyper' => equal($n, $l.elems), 'race' => equal($m, $l.elems), 'sum' => equal($sum, $l.sum)) };
law '`hyper for` over a hyper with a batch of its own', @lists, -> $l { my @v = do hyper for $l.hyper(:batch(1), :degree(3)) -> $x { $x - 1 }; alike(@v.List, $l.map(* - 1).List) };
law '`lazy for` runs no body until it is read, then as many as are read', pairs-of((1 .. 12).list, (0 .. 5).list, :n(60)), -> $n, $k { my $ran = 0;
    my $s = lazy for ^$n { $ran++; $_ * 3 }; my $before = $ran; my @got = $s.head($k);
    ('before' => equal($before, 0), 'ran' => equal($ran, $k min $n), 'values' => alike(@got.List, (^($k min $n)).map(* * 3).List)) };
law 'an exception in the body of `hyper for` comes out', (1 .. 12).list, -> $n {
    ('hyper' => throws-a({ hyper for ^$n { die 'x' if $_ == $n - 1 }; 1 }), 'race' => throws-a({ race for ^$n { die 'x' if $_ == 0 }; 1 })) };

law 'a plain for over ten thousand elements of a hyper or a race stays on this thread, as a block and as a postfix', <hyper race>, -> $m { my $here = $*THREAD.id; my $block = 0; my $postfix = 0; my $n = 0;
    for (^10000)."$m"().map(* + 1) { $n++; $block++ if $*THREAD.id != $here }; ($n++; $postfix++ if $*THREAD.id != $here) for (^10000)."$m"().map(* + 1);
    ('elements' => equal($n, 20000), 'block' => equal($block, 0), 'postfix' => equal($postfix, 0)) };
law '`hyper for` and `race for` over ten thousand elements use other threads', <hyper race>, -> $m { my $here = $*THREAD.id; my atomicint $elsewhere = 0; my atomicint $n = 0;
    if $m eq 'hyper' { hyper for ^10000 { $n⚛++; $elsewhere⚛++ if $*THREAD.id != $here } } else { race for ^10000 { $n⚛++; $elsewhere⚛++ if $*THREAD.id != $here } };
    ('elements' => equal($n, 10000), 'other threads' => $elsewhere > 0) };

done-laws;
