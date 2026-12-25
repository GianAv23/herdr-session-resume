#!/usr/bin/perl
# Claude Code SessionStart hook: tells Herdr Core how to reopen this conversation
# after a reboot or crash (OSC 7577). Herdr drops the command by itself when Claude exits.
use strict;
use warnings;

# Outside a Herdr terminal there is nothing to do; exit before loading modules.
my $token = $ENV{OSC7577_TOKEN} or exit 0;

require Digest::SHA;
require MIME::Base64;
require Fcntl;

my $input = do { local $/; <STDIN> } // '';
my ($id) = $input =~ /"session_id"\s*:\s*"([0-9A-Fa-f-]{36})"/ or exit 0;

# Hooks have no controlling terminal, so write to the one Claude itself runs on.
# Claude without a terminal (background agents, scripts) is skipped.
my $claude = getppid();
my ($tty) = `/bin/ps -o tty= -p $claude` =~ /^(ttys\d+)\s*$/ or exit 0;

my $argv = join ',', map { MIME::Base64::encode_base64($_, '') } 'claude', '--resume', $id;
my $body = "pid=$claude:time=" . time() . ":argv=$argv";
my $mac = Digest::SHA::sha256_hex("$body:$token");

sysopen(my $out, "/dev/$tty", Fcntl::O_WRONLY() | Fcntl::O_NOCTTY() | Fcntl::O_NONBLOCK())
    or die "herdr-resume: cannot open /dev/$tty: $!\n";
# One write, so the sequence is not split by Claude's own drawing.
my $message = "\e]7577;$body:mac=$mac\e\\";
my $sent = syswrite($out, $message);
die "herdr-resume: could not send the resume command to Herdr\n"
    unless defined $sent && $sent == length $message;
