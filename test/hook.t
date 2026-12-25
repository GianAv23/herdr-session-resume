#!/usr/bin/perl
# Runs the hook inside a throwaway terminal and checks the message Herdr would receive.
use strict;
use warnings;
use Digest::SHA qw(sha256_hex);
use File::Temp qw(tempdir);
use FindBin qw($Bin);
use MIME::Base64 qw(decode_base64);
use Test::More;

my $hook = "$Bin/../hooks/herdr-resume.pl";
my $dir = tempdir(CLEANUP => 1);
my $id = '00000000-0000-4000-8000-000000000000';
my $run = 0;

# The shell stands in for Claude: it owns the terminal and is the hook's parent.
sub terminal_output {
    my ($input, $token) = @_;
    my $log = "$dir/" . ++$run;
    local $ENV{HOOK} = $hook;
    local $ENV{INPUT} = $input;
    local $ENV{OSC7577_TOKEN} = $token;
    delete $ENV{OSC7577_TOKEN} unless defined $token;
    my $command = 'printf %s "$INPUT" | /usr/bin/perl "$HOOK"; echo "exit=$?"';
    system("/usr/bin/script -q '$log' /bin/sh -c '$command' </dev/null >/dev/null 2>&1");
    open(my $file, '<', $log) or die "no terminal output: $!";
    local $/;
    return <$file>;
}

my $output = terminal_output(qq({"session_id":"$id","source":"startup"}), 'test-token');
like($output, qr/exit=0/, 'the hook succeeds');
my ($body, $mac) = $output =~ /\e\]7577;(.*):mac=([0-9a-f]{64})\e\\/;
ok(defined $body, 'it sends one OSC 7577 message') or BAIL_OUT("unexpected output: $output");
is($mac, sha256_hex("$body:test-token"), 'the message is signed with the terminal token');
my ($pid, $time, $argv) = $body =~ /^pid=(\d+):time=(\d+):argv=(\S+)$/;
ok($pid, 'it names the owning process');
cmp_ok(abs(time() - $time), '<', 10, 'the timestamp is current');
is_deeply([map { decode_base64($_) } split /,/, $argv], ['claude', '--resume', $id], 'it resumes this conversation');
unlike($output, qr/test-token/, 'the token is never printed');

for my $case (
    ['outside Herdr', qq({"session_id":"$id"}), undef],
    ['without a session ID', '{}', 'test-token'],
    ['with an unsafe session ID', '{"session_id":"x; rm -rf /"}', 'test-token'],
) {
    my ($name, $input, $token) = @$case;
    my $quiet = terminal_output($input, $token);
    like($quiet, qr/exit=0/, "$name: it succeeds");
    unlike($quiet, qr/\e\]7577/, "$name: it sends nothing");
}

done_testing();
