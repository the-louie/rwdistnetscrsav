# rwdistnetscrsav

RabbitWalker distributed network screensaver. A small Perl server and client from 2002 to 2005 that turn a row of computers into one long display and scroll text across all of them, in big block letters. It was written for the row of seats the computer club RabbitWalker used to book at DreamHack, where 10 to 15 machines scrolled "RabbitWalker" together.

## How it works

One server, one client per screen. Each client is started with its place in the row (0, 1, 2 ...). The server sends the text and then a clock pulse every second, and each client works out by itself which four letters to draw, `((place * 4) + pulse) % length`. The letters come from the 8x8 font in `ascii.dat`.

`protocol.txt` describes protocol v0.3 (2002), which has a lot more than the client ever did (other directions, blink, wave, rotation, "fire"). The client only scrolls right to left.

## Running it

This is the code as it was in 2005, not cleaned up.

- Needs Perl and the `Term::Screen` module from CPAN.
- The client's server address is hardcoded (`PeerAddr` in `client.pl`), change it to where the server runs.
- Modern Perl no longer looks for files in the current directory, so the client needs `PERL5LIB=.` to find `ascii.dat`.
- The letters are drawn with byte `\333`, the full block in the old IBM PC character set (CP437). In a UTF-8 terminal, change `$_PRINTCHAR` in `client.pl` to something else.

```
perl server.pl                     # listens on TCP port 9000
PERL5LIB=. perl client.pl 0        # first screen
PERL5LIB=. perl client.pl 1        # second screen, and so on (max 15)
```

Press any key in a client to quit.

## History

- 2002: first client and the font
- 2005: server, client v0.07 and protocol v0.3, the last version

Thanks to Junyer for the big hints.
