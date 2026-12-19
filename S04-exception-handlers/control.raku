# Laws behind roast/S04-exception-handlers/control.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = flat small-ints(:max(9)), ints(:n(30));
my @words = words-domain(:n(60));
my @lists = int-lists;

# Each control statement, and the class of the control exception it raises.
my %raises =
    'next'    => 'CX::Next',
    'last'    => 'CX::Last',
    'redo'    => 'CX::Redo',
    'warn'    => 'CX::Warn',
    'take'    => 'CX::Take',
    'return'  => 'CX::Return',
    'proceed' => 'CX::Proceed',
    'succeed' => 'CX::Succeed',
    'emit'    => 'CX::Emit',
    'done'    => 'CX::Done';

sub raise($kind) {
    my $seen = 'nothing';
    my sub run {
        {
            if    $kind eq 'next'    { next }
            elsif $kind eq 'last'    { last }
            elsif $kind eq 'redo'    { redo }
            elsif $kind eq 'warn'    { warn 'careful' }
            elsif $kind eq 'take'    { take 1 }
            elsif $kind eq 'return'  { return 1 }
            elsif $kind eq 'proceed' { proceed }
            elsif $kind eq 'succeed' { succeed }
            elsif $kind eq 'emit'    { emit 1 }
            elsif $kind eq 'done'    { done }
            CONTROL { default { $seen = .^name } }
        }
        1
    }
    run();
    $seen
}

law 'each control statement raises a control exception of its own class, which CONTROL catches', %raises.keys.sort, -> $kind {
    same-str(raise($kind), %raises{$kind}) };
law 'CATCH does not see a control exception; CONTROL does', <next last redo warn take>, -> $kind {
    my ($catch, $control) = False, False;
    {
        given $kind {
            when 'next' { next }
            when 'last' { last }
            when 'redo' { redo }
            when 'warn' { warn 'careful' }
            when 'take' { take 1 }
        }
        CATCH   { default { $catch = True } }
        CONTROL { default { $control = True } }
    }
    ('CATCH' => !$catch, 'CONTROL' => $control) };
law 'CONTROL does not see what die throws', @words, -> $w {
    my ($catch, $control) = False, False;
    {
        die $w;
        CONTROL { default { $control = True } }
        CATCH   { default { $catch = True } }
    }
    $catch && !$control };

# ---- warn ----

law 'warn raises CX::Warn with its message, and resume goes on after it', @words, -> $w {
    my (@t, $message);
    {
        @t.push: 'before';
        warn $w;
        @t.push: 'after';
        CONTROL { when CX::Warn { $message = .message; .resume } }
    }
    ('message' => same-str($message, $w), 'trace' => alike(@t, ['before', 'after'])) };
law 'n warnings in a loop are n control exceptions, and the loop runs to its end', (0 .. 9).list, -> $n {
    my @messages;
    my $done = 0;
    {
        for ^$n { warn "w$_"; $done++ }
        CONTROL { when CX::Warn { @messages.push: .message; .resume } }
    }
    ('messages' => alike(@messages, [(^$n).map({ "w$_" })]), 'done' => equal($done, $n)) };
law 'a warning passes d calls up to the CONTROL that takes it', (0 .. 8).list, -> $depth {
    my @t;
    my sub down($d) { $d == 0 ?? warn('deep') !! down($d - 1); @t.push: $d }
    {
        down($depth);
        CONTROL { when CX::Warn { @t.push: 'warned'; .resume } }
    }
    alike(@t, ['warned', |(0 .. $depth)]) };
law 'a warning that CONTROL does not resume ends the block', @ints.head(20), -> $x {
    my @t;
    {
        @t.push: 'before';
        warn 'stop';
        @t.push: 'after';
        CONTROL { when CX::Warn { @t.push: 'control' } }
    }
    alike(@t, ['before', 'control']) };
law 'quietly is a CONTROL that resumes every warning', (0 .. 9).list, -> $n {
    my ($quiet, $control) = 0, 0;
    quietly { for ^$n { warn 'w'; $quiet++ } }
    { for ^$n { warn 'w'; $control++ }; CONTROL { when CX::Warn { .resume } } }
    equal($quiet, $n) && equal($control, $n) };

# ---- CONTROL beside ordinary control flow ----

law 'a CONTROL that only takes warnings leaves next and last to the loop', @lists, -> @l {
    my @seen;
    for @l {
        CONTROL { when CX::Warn { .resume } }
        next if $_ < 0;
        last if $_ == 5;
        warn 'zero' if $_ == 0;
        @seen.push: $_;
    }
    my $stop = @l.first(* == 5, :k) // @l.elems;
    alike(@seen, [@l.head($stop).grep(* >= 0)]) };
law 'a CONTROL that takes next ends the iteration as next does', @lists, -> @l {
    my (@seen, $taken);
    for @l {
        CONTROL { when CX::Next { $taken++ } }
        next if $_ < 0;
        @seen.push: $_;
    }
    ('seen' => alike(@seen, [@l.grep(* >= 0)]), 'taken' => equal($taken // 0, +@l.grep(* < 0))) };
done-laws;
