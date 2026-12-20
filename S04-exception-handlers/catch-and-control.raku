# Laws behind roast/S04-exception-handlers/catch.t and control.t: where a CATCH or CONTROL applies, and what it may do.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @words = words-domain(:n(30));
my class X::Mine is Exception { has $.n; method message { "mine $!n" } }
my class CX::Mine does X::Control { has $.n; method message { "mine $!n" } }

law 'a CATCH belongs to its own block: not to the else, elsif or if beside it', (0 .. 2).list, -> $which { my @caught;
    my &in-if = { if $_ == 0 { CATCH { default { @caught.push: 'if' } }; die 'a' } elsif $_ == 1 { die 'b' } else { die 'c' } };
    my &in-else = { if $_ == 0 { die 'a' } elsif $_ == 1 { die 'b' } else { CATCH { default { @caught.push: 'else' } }; die 'c' } };
    my $a = exception-of({ in-if($which); 1 }); my $b = exception-of({ in-else($which); 1 });
    ('if' => $a.defined === ($which != 0), 'else' => $b.defined === ($which != 2), 'caught' => alike(@caught, $which == 0 ?? ['if'] !! $which == 2 ?? ['else'] !! [])) };
law 'when in a CATCH may name the value that was thrown', (^8).list, -> $n { my $s = ''; { die $n; CATCH { when 1 { $s ~= 'a' }; when 2 { $s ~= 'b' }; when 3 | 4 { $s ~= 'c' }; when 'text' { $s ~= 'd' }; default { $s ~= 'z' } } }
    same-str($s, $n == 1 ?? 'a' !! $n == 2 ?? 'b' !! $n == 3 || $n == 4 ?? 'c' !! 'z') };
law 'what a CATCH throws is handled by a CATCH inside it, beside its clause or in it, and goes no further', pairs-of(@words, @words), -> $a, $b { my @t; my $out = False;
    { { die $a; CATCH { default { @t.push: .message; die $b }; CATCH { default { @t.push: .message } } } }; CATCH { default { $out = True } } }
    { { die $a; CATCH { default { @t.push: .message; die $b; CATCH { default { @t.push: .message } } } } }; CATCH { default { $out = True } } }
    alike(@t, [$a, $b, $a, $b]) && !$out };
law 'an exception of a class that does X::Control goes to CONTROL and never to CATCH; any other the other way', pairs-of((^20).list, (True, False).list), -> $n, $control { my (@control, @catch);
    { CONTROL { default { @control.push: $_ } }; CATCH { default { @catch.push: $_ } }; ($control ?? CX::Mine !! X::Mine).new(:$n).throw }
    my ($has, $not) = $control ?? (@control, @catch) !! (@catch, @control);
    ('once' => equal($has.elems, 1), 'the other none' => equal($not.elems, 0), 'the object' => $has[0].n == $n && $has[0].^name eq ($control ?? 'CX::Mine' !! 'X::Mine')) };
law 'a CONTROL that rethrows a warning hands it to the CONTROL around it; one that resumes does not', lists-of(@words.head(4), :n(60)), -> $l { my $keep = @words[0]; my (@inner, @outer, @after);
    { CONTROL { when CX::Warn { @outer.push: .message; .resume } }
      { CONTROL { when CX::Warn & { .message eq $keep } { @inner.push: .message; .resume }; default { .rethrow } }
        for $l.list { warn $_; @after.push: $_ } } }
    ('resumed inside' => alike(@inner, [$l.grep(* eq $keep)]), 'handed on' => alike(@outer, [$l.grep(* ne $keep)]), 'the code goes on' => alike(@after, [$l.list])) };

done-laws;
